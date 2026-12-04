public with sharing class GenericJsonTableController {
    @AuraEnabled(cacheable=true)
    public static GenericJsonDeserializerService.TableResponse deserializeForTable(String jsonString, String mappingApiName) {
        return GenericJsonDeserializerService.deserializeForTable(jsonString, mappingApiName);
    }
}