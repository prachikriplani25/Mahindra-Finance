/**
** @author        Abdul Hussain
** @date          25/10/2023
** @description   Test class for NumberToWordConversion
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         25/10/2023      UDBTEY-3289      Initial Version
*/
@isTest
public class NumberToWordConversionTest {
    
    /**
    * @description To test the NumberToWordConversion
    **/
    @isTest
    private static void testNumberToWordConversion(){
        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
        //maximum limit
        String numberInWords = NumberToWordConversion.convertToText(999999999);
        //more than limit
        String numberInWords2 = NumberToWordConversion.convertToText(1999999999);
        //negative number
        String numberInWords3 = NumberToWordConversion.convertToText(-12);
            
        Test.stopTest();
            
         System.assertEquals('Ninety Nine Crore Ninety Nine  Lakh Ninety Nine  Thousand  Nine  Hundred and Ninety Nine',numberInWords.trim(),'result should be vlaid');
		 System.assert(String.isBlank(numberInWords2),'result should be blank');
         System.assert(String.isBlank(numberInWords3),'result should be blank');
        }
    }

}