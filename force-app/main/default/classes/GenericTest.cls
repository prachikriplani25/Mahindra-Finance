/**
 * @description       : GenericTest class is used for testing Global Constants and Generic Exception class 
 * Constants class is used to store final static string to reference in Apex which cant be covered in test class directly.Hence created a test method in constants class to get coverage for same.
 * GenericException Class is used to throw custom exception.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 05-19-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public with sharing class GenericTest {
    @isTest
    public static void constantsTest(){
        Test.startTest();
        GlobalConstants gc = new GlobalConstants();
        String value = gc.methodForCoverage();
        Test.stopTest();
        System.assertEquals('NULL',value,'Matching');
    }
    @isTest
    public static void exceptionTest(){
        Test.startTest();
        GenericException gc = new GenericException();
        String value = gc.methodForCoverage();
        Test.stopTest();
        System.assertEquals('NULL',value,'Matching');
    }
}