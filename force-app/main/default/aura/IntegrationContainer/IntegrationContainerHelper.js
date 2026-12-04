({
    // This method fetches the integration status details along with associated mapper information
    // The details are passed to each individual status entry instance to display in a timeline
    getConfiguration: function (component) {
        let objMappingDetails = component.get("c.fetchIntegrationStatusRecords");
        objMappingDetails.setParams({recordId: component.get("v.recordId"), objectName: component.get("v.sObjectName")});
        objMappingDetails.setCallback(this, function (response) {
            let state = response.getState();
            if (state === "SUCCESS") {
                component.set('v.responseWrapper', response.getReturnValue());
                component.set('v.isOwner', response.getReturnValue().isOwner);
            }
        });
        $A.enqueueAction(objMappingDetails);
    }
})