({
    init: function (component, event, helper) {
        var flow = component.find("flowData");
        var flowName = component.get("v.flowName");
       
        // Start the Flow
        flow.startFlow(flowName);
    },
    handleStatusChange: function (component, event, helper) {
        if (event.getParam('status') === "FINISHED") {
            // Get Flow outputs
            var outputVariables = event.getParam('outputVariables');
            var recordId;
            
            // Find your new record Id from output variables
            for (var i = 0; i < outputVariables.length; i++) {
                if (outputVariables[i].name === "varNewRecordId") {
                    recordId = outputVariables[i].value;
                    break;
                }
            }
            
            if (recordId) {
                // Navigate to the newly created record
                var navEvt = $A.get("e.force:navigateToSObject");
                navEvt.setParams({
                    "recordId": recordId,
                    "slideDevName": "related"
                });
                navEvt.fire();
            }
        }
    }
});