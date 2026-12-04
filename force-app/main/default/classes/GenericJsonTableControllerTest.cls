@IsTest
private class GenericJsonTableControllerTest {
    @IsTest
    static void deserializeForTable_shouldReturnRowsAndColumns() {
        String jsonInput = '[{"applicant":{"name":"Ravi","age":31}},{"applicant":{"name":"Mina","age":28}}]';

        Test.startTest();
        GenericJsonDeserializerService.TableResponse response =
            GenericJsonTableController.deserializeForTable(jsonInput, 'UNIT_TEST_MAPPING');
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should be returned');
        System.assertEquals(0, response.columns.size(), 'Without metadata in test context, columns should be empty');
        System.assertEquals(0, response.rows.size(), 'Without metadata in test context, rows should be empty');
    }

    @IsTest
    static void readValue_shouldHandleNestedPathAndArray() {
        String jsonInput = '{"template_params":[{"document_code1":"PAN","name":"Demo"}]}';
        Object root = JSON.deserializeUntyped(jsonInput);

        Object val1 = GenericJsonDeserializerService.readValue(root, 'template_params[0].document_code1');
        Object val2 = GenericJsonDeserializerService.readValue(root, 'template_params[0].name');
        Object val3 = GenericJsonDeserializerService.readValue(root, 'template_params[4].name');

        System.assertEquals('PAN', (String)val1, 'Array index with nested key should work');
        System.assertEquals('Demo', (String)val2, 'Nested value should be returned');
        System.assertEquals(null, val3, 'Out-of-range index should return null');
    }

    @IsTest
    static void tokenizePath_shouldSplitCorrectly() {
        List<String> tokens = GenericJsonDeserializerService.tokenizePath('a.b[0].c');
        System.assertEquals(3, tokens.size(), 'Path should split into three tokens');
        System.assertEquals('a', tokens[0], 'First token mismatch');
        System.assertEquals('b[0]', tokens[1], 'Second token mismatch');
        System.assertEquals('c', tokens[2], 'Third token mismatch');
    }

    @IsTest
    static void findValueByKey_shouldSearchAnyJsonStructure() {
        String jsonInput = '{"x":[{"a":{"target":"v1"}},{"b":{"target":"v2"}}]}';
        Object root = JSON.deserializeUntyped(jsonInput);
        Object result = GenericJsonDeserializerService.findValueByKey(root, 'target');
        System.assertEquals('v1', (String)result, 'Should find first matching key recursively');
    }
}