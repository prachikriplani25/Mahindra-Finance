import { LightningElement, track ,api, wire} from 'lwc';
import getAllUsersFromHirerchy from '@salesforce/apex/GetReferToUsers.getAllUsersFromHirerchy';
export default class ReferApprovalCmp extends LightningElement {
    isListening = false;
    pickListOrdered;
    @track referredUserId;
    @api recordsToBeDisplayed = {};
    @api recordId;
    @track filteredList ;
    @track selectedUserId = '';
    searchResults;
    selectedSearchResult;
    @track referedUserList;

    

    handleUserSelection(event){
        // key = userId when selected; null when user clears the selection
        this.referredUserId = (event.detail && event.detail.key) ? event.detail.key : null;;
        console.log('this.referredUserId : ',this.referredUserId);
        const valueSelectedEvent = new CustomEvent('lookupselected', {detail:  this.referredUserId });
        this.dispatchEvent(valueSelectedEvent);
    }

    @wire(getAllUsersFromHirerchy,{oppId: '$recordId'})
    wiredData(result) {
        const { error, data } = result;
        if(data){
            
             let usersMap = {};
             usersMap[''] = 'NONE';
            data.forEach(item => {
                // key = userId (used internally for selection/event)
                // value = display label (rendered in dropdown list)
                usersMap[item.userId] = item.name+' ('+item.sapId+') '+' ('+item.role+'-'+item.Level+')';
               
            });
             console.log('usersMap : ',usersMap);
           this.referedUserList = usersMap;
            console.log('usersMap : ',usersMap);
            
        }
        else if(error){
            console.log('error : ',error);
        }
    }


    

}