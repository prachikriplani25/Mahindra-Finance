public inherited sharing class GenericJsonDeserializerService {
    public class TableColumn {
        @AuraEnabled public String label;
        @AuraEnabled public String fieldName;
        @AuraEnabled public String type;
    }

    public class TableResponse {
        @AuraEnabled public List<TableColumn> columns;
        @AuraEnabled public List<Map<String, Object>> rows;
    }

    public class MappingInfo {
        public String fieldName;
        public String label;
        public String type;
        public String key;
        public String parentPath;
        public Integer arrayIndex;
        public String jsonPath;
    }

    public static TableResponse deserializeForTable(String jsonString, String mappingApiName) {
        TableResponse response = new TableResponse();
        response.columns = new List<TableColumn>();
        response.rows = new List<Map<String, Object>>();

        if (String.isBlank(jsonString) || String.isBlank(mappingApiName)) {
            return response;
        }

        List<MappingInfo> mappings = getMappings(mappingApiName);
        if (mappings.isEmpty()) {
            return response;
        }

        for (MappingInfo mapping : mappings) {
            TableColumn col = new TableColumn();
            col.fieldName = mapping.fieldName;
            col.label = mapping.label;
            col.type = mapping.type;
            response.columns.add(col);
        }

        Object root = JSON.deserializeUntyped(jsonString);
        List<Object> rowSources = determineRowSources(root, mappings);
        Integer rowCounter = 0;
        for (Object rowSource : rowSources) {
            Map<String, Object> row = new Map<String, Object>();
            row.put('Id', 'row-' + String.valueOf(rowCounter));
            rowCounter++;

            for (MappingInfo mapping : mappings) {
                row.put(mapping.fieldName, resolveValue(root, rowSource, mapping));
            }
            response.rows.add(row);
        }
        return response;
    }

    @TestVisible
    private static List<MappingInfo> getMappings(String mappingApiName) {
        List<MappingInfo> mappings = new List<MappingInfo>();
        for (JsonMapper__mdt rec : [
            SELECT Field_Api_Name__c, Field_Type__c, Json_Key__c, Parent_Json_key__c, No_of_Array_Items__c, Value__c
            FROM JsonMapper__mdt
            WHERE API__c = :mappingApiName AND Active__c = true
            WITH SYSTEM_MODE
            ORDER BY Json_Node_Level__c ASC, Json_Key__c ASC
        ]) {
            MappingInfo mapping = new MappingInfo();
            mapping.fieldName = String.isNotBlank(rec.Field_Api_Name__c) ? rec.Field_Api_Name__c : rec.Json_Key__c;
            mapping.label = prettifyLabel(mapping.fieldName);
            mapping.type = getDatatableType(rec.Field_Type__c);
            mapping.key = String.isNotBlank(rec.Json_Key__c) ? rec.Json_Key__c.trim() : '';
            mapping.parentPath = String.isNotBlank(rec.Parent_Json_key__c) ? rec.Parent_Json_key__c.trim() : null;
            mapping.arrayIndex = rec.No_of_Array_Items__c != null ? Integer.valueOf(rec.No_of_Array_Items__c) : null;
            mapping.jsonPath = buildJsonPath(mapping.parentPath, mapping.key, mapping.arrayIndex);
            mappings.add(mapping);
        }
        return mappings;
    }

    @TestVisible
    private static List<Object> determineRowSources(Object root, List<MappingInfo> mappings) {
        for (MappingInfo mapping : mappings) {
            if (String.isBlank(mapping.parentPath) || mapping.arrayIndex != null) {
                continue;
            }
            Object candidate = readValue(root, mapping.parentPath);
            if (candidate instanceof List<Object>) {
                List<Object> items = (List<Object>)candidate;
                if (!items.isEmpty()) {
                    return items;
                }
            }
        }
        return normalizeRows(root);
    }

    @TestVisible
    private static List<Object> normalizeRows(Object root) {
        List<Object> rows = new List<Object>();
        if (root == null) {
            return rows;
        }
        if (root instanceof List<Object>) {
            rows.addAll((List<Object>)root);
            return rows;
        }
        rows.add(root);
        return rows;
    }

    @TestVisible
    private static Object resolveValue(Object root, Object rowSource, MappingInfo mapping) {
        if (rowSource instanceof Map<String, Object>) {
            Object scoped = readValue(rowSource, mapping.jsonPath);
            if (scoped != null) {
                return scoped;
            }
        }

        Object globalMatch = readValue(root, mapping.jsonPath);
        if (globalMatch != null) {
            return globalMatch;
        }

        if (String.isNotBlank(mapping.key)) {
            return findValueByKey(root, mapping.key);
        }
        return null;
    }

    @TestVisible
    private static String buildJsonPath(String parentPath, String key, Integer arrayIndex) {
        String parent = String.isNotBlank(parentPath) ? parentPath.trim() : '';
        if (arrayIndex != null && arrayIndex >= 0) {
            parent += '[' + String.valueOf(arrayIndex) + ']';
        }
        if (String.isBlank(parent)) {
            return key;
        }
        if (String.isBlank(key)) {
            return parent;
        }
        return parent + '.' + key;
    }

    @TestVisible
    private static Object findValueByKey(Object node, String key) {
        if (node == null || String.isBlank(key)) {
            return null;
        }
        if (node instanceof Map<String, Object>) {
            Map<String, Object> asMap = (Map<String, Object>)node;
            if (asMap.containsKey(key)) {
                return asMap.get(key);
            }
            for (Object child : asMap.values()) {
                Object result = findValueByKey(child, key);
                if (result != null) {
                    return result;
                }
            }
            return null;
        }
        if (node instanceof List<Object>) {
            for (Object child : (List<Object>)node) {
                Object result = findValueByKey(child, key);
                if (result != null) {
                    return result;
                }
            }
        }
        return null;
    }

    @TestVisible
    private static String getDatatableType(String fieldType) {
        if (String.isBlank(fieldType)) {
            return 'text';
        }
        String normalized = fieldType.toLowerCase();
        if (normalized == 'number') {
            return 'number';
        }
        if (normalized == 'boolean') {
            return 'boolean';
        }
        if (normalized == 'date') {
            return 'date';
        }
        return 'text';
    }

    @TestVisible
    private static String prettifyLabel(String value) {
        if (String.isBlank(value)) {
            return 'Column';
        }
        String normalized = value.replace('__c', '').replace('_', ' ').trim();
        return String.isBlank(normalized) ? 'Column' : normalized;
    }

    @TestVisible
    private static Object readValue(Object source, String path) {
        if (source == null || String.isBlank(path)) {
            return null;
        }
        Object currentNode = source;
        for (String token : tokenizePath(path)) {
            if (currentNode == null) {
                return null;
            }

            if (token.endsWith(']')) {
                Integer start = token.indexOf('[');
                if (start <= 0) {
                    return null;
                }
                String name = token.substring(0, start);
                String indexValue = token.substring(start + 1, token.length() - 1);
                Integer idx;
                try {
                    idx = Integer.valueOf(indexValue);
                } catch (Exception ex) {
                    return null;
                }
                if (!(currentNode instanceof Map<String, Object>)) {
                    return null;
                }
                Object listNode = ((Map<String, Object>)currentNode).get(name);
                if (!(listNode instanceof List<Object>)) {
                    return null;
                }
                List<Object> listValues = (List<Object>)listNode;
                if (idx < 0 || idx >= listValues.size()) {
                    return null;
                }
                currentNode = listValues[idx];
            } else {
                if (!(currentNode instanceof Map<String, Object>)) {
                    return null;
                }
                currentNode = ((Map<String, Object>)currentNode).get(token);
            }
        }
        return currentNode;
    }

    @TestVisible
    private static List<String> tokenizePath(String path) {
        List<String> tokens = new List<String>();
        String currentToken = '';
        Boolean inBracket = false;
        for (Integer i = 0; i < path.length(); i++) {
            String ch = path.substring(i, i + 1);
            if (ch == '[') {
                inBracket = true;
                currentToken += ch;
            } else if (ch == ']') {
                inBracket = false;
                currentToken += ch;
            } else if (ch == '.' && !inBracket) {
                if (String.isNotBlank(currentToken)) {
                    tokens.add(currentToken.trim());
                    currentToken = '';
                }
            } else {
                currentToken += ch;
            }
        }
        if (String.isNotBlank(currentToken)) {
            tokens.add(currentToken.trim());
        }
        return tokens;
    }
}