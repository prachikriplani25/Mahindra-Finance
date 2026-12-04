/**
** @author         
** @date          17/12/2024
** @description   This class is used to store data to org cache.
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**                     17/12/2024                       Initial Version
**
*/
public without sharing class MFOrgCacheController {

    /**
    * @description    constractor
    **/
    public MFOrgCacheController() {  
    }
    /**
    * @description    This class is used to get contract details for the applicant
    * @param clusterId 
    **/
    public static Object getContractDetails(String clusterId){
        return Cache.Org.get(clusterId);
    }
    /**
    * @description   used to put data to cache
    * @param clusterId
    * @param result 
    **/
    public static void addContractDetails(String clusterId, Object result){
        Cache.Org.put(clusterId, result);
    }
    /**
    * @description    used to remove the data from cache
    * @param clusterId 
    **/
    public static void removeContractDetails(String clusterId){
        Cache.Org.remove(clusterId);
    }
}