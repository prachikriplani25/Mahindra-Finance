/**
** @author       		Arvind Kumar Srivastava
** @date          		08/01/2026
** @description   		Test class for GenericRecordFormController
**/
@IsTest
public class GenericRecordFormControllerTest {

    @IsTest
    static void testGetFieldSetFields_ValidInput() {
        String objectApiName = 'Opportunity';
        String fieldSetName = 'FES_Disbursement_Fields';

        Test.startTest();
        List<String> fields = GenericRecordFormController.getFieldSetFields(
            objectApiName,
            fieldSetName
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(
            null,
            fields,
            'Returned field list should not be null'
        );
        System.assert(
            fields.size() > 0,
            'Field set should return at least one field'
        );
    }

    @IsTest
    static void testGetFieldSetFields_InvalidObject() {
        Test.startTest();
        List<String> fields = GenericRecordFormController.getFieldSetFields(
            'InvalidObject__c',
            'AnyFieldSet'
        );
        Test.stopTest();

        System.assertEquals(
            0,
            fields.size(),
            'Invalid object should return empty list'
        );
    }

    @IsTest
    static void testGetFieldSetFields_InvalidFieldSet() {
        Test.startTest();
        List<String> fields = GenericRecordFormController.getFieldSetFields(
            'Account',
            'Invalid_Field_Set'
        );
        Test.stopTest();

        System.assertEquals(
            0,
            fields.size(),
            'Invalid field set should return empty list'
        );
    }

    @IsTest
    static void testGetFieldSetFields_BlankParameters() {
        Test.startTest();
        List<String> fields1 = GenericRecordFormController.getFieldSetFields(
            '',
            'TestFieldSet'
        );

        List<String> fields2 = GenericRecordFormController.getFieldSetFields(
            'Account',
            ''
        );

        List<String> fields3 = GenericRecordFormController.getFieldSetFields(
            null,
            null
        );
        Test.stopTest();

        System.assertEquals(0, fields1.size(), 'Blank object name should return empty list');
        System.assertEquals(0, fields2.size(), 'Blank field set name should return empty list');
        System.assertEquals(0, fields3.size(), 'Null parameters should return empty list');
    }
}