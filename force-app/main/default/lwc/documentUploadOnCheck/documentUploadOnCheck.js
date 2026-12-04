import { LightningElement, api, track } from 'lwc';
import DEALER_LIMIT_EXCEEDED_LABEL from '@salesforce/label/c.Dealer_Recommendation_Limit_Exceeded';
import DEALER_ALREADY_RECOMMENDED_LABEL from '@salesforce/label/c.Dealer_Already_Recommended_By_Another_User';
import UPLOAD_FILE_FORMAT from '@salesforce/label/c.LWC_Upload_File_Format';

/**
 * Component to handle Dealer Recommendation checkbox and document upload
 * AC1: Display checkbox with document upload enforcement
 * AC2: Mandatory document upload when 'Yes' is selected
 * AC3: Optional document when 'No' is selected
 * AC6: Disable checkbox when limit is exceeded
 * AC7: Display real-time limit information
 * @author Story Implementation - Dealer Green Channel
 */
export default class DocumentUploadOnCheck extends LightningElement {

    @api recordId;
    @track isChecked = false;
    
    // To Disable checkbox if already recommended by another credit user
    @api disableDealerRecomendation;
    
    // Dealer recommendation limit information from parent
    @api dealerLimitInfo;

    // To set initial checkbox state based on whether dealer is already recommended
    @api dealerRecomended;
    
    /**
     * Existing document information wrapper
     * Structure: { documentName: String, previewUrl: String }
     */
    @api existingDocumentInfo;
    
    // Custom Label for limit exceeded message
    label = {
        dealerLimitExceeded: DEALER_LIMIT_EXCEEDED_LABEL,
        dealerAlreadyRecommended: DEALER_ALREADY_RECOMMENDED_LABEL,
        uploadFileFormat: UPLOAD_FILE_FORMAT
    };
    
    @track disableUpload;
    @track documentChecklists=[];
    @track uploadedFileName;
    @track dealerRecommendationOptions = [
        {
            label: 'Yes',
            value: 'Yes',
        },
        {
            label: 'No',
            value: 'No'
        }
    ];
    connectedCallback(){
        console.log('disableDealerRecomendation',this.disableDealerRecomendation);
        console.log('dealerLimitInfo', this.dealerLimitInfo);
        console.log('dealerRecomended', this.dealerRecomended);
        console.log('existingDocumentInfo', JSON.stringify(this.existingDocumentInfo));
        
        // Initialize document checklist array
        let docChecklist = {
            rownumber : 1,
            filename :'',
            isInitialStage : true,
            View_Document__c : false,
        };
        this.documentChecklists.push(docChecklist);

        // Set initial checkbox state based on dealerRecomended input
        //this.isChecked = this.dealerRecomended;
    }
    
    /**
     * AC6, AC7: Check if checkbox should be disabled
     * Disable if:
     * 1. Already recommended by another user (disableDealerRecomendation = true)
     * 2. Available limit is 0 or less (limit exceeded)
     */
    get isCheckboxDisabled() {
        // Check if limit is exceeded from parent component data
        if(this.dealerLimitInfo?.isLimitExceeded) {
            return true;
        }
        return this.disableDealerRecomendation || false;
    }
    
    /**
     * AC7: Display limit information to user
     * Show total limit, consumed count, and available count
     */
    get showLimitInfo() {
        return this.dealerLimitInfo?.totalLimit != null && 
               this.dealerLimitInfo.totalLimit > 0;
    }
    
    get limitDisplayText() {
        if(!this.showLimitInfo) return '';
        
        return `Total: ${this.dealerLimitInfo.totalLimit} | ` +
               `Consumed: ${this.dealerLimitInfo.consumedCount} | ` +
               `Available: ${this.dealerLimitInfo.availableCount}`;
    }
    
    /**
     * AC6: Display error message when limit is exceeded
     * Uses custom label with dynamic frequency parameter
     */
    get limitExceededMessage() {
        if(this.dealerLimitInfo?.isLimitExceeded) {
            // Replace {0} placeholder with frequency value (monthly, quarterly, annually)
            const frequency = this.dealerLimitInfo.frequency.toLowerCase();
            return this.label.dealerLimitExceeded.replaceAll('{0}', frequency);
        }
        return '';
    }
    
    /**
     * Display warning message when dealer is already recommended by another credit user
     */
    get dealerAlreadyRecommendedMessage() {
        if(this.disableDealerRecomendation) {
            return this.label.dealerAlreadyRecommended;
        }
        return '';
    }
    
    /**
     * Check if existing uploaded document should be displayed
     * Show when dealer is already recommended and document exists
     */
    get showExistingDocument() {
        return this.existingDocumentInfo?.documentName && 
               this.existingDocumentInfo?.previewUrl;
    }
    
    /**
     * Get existing document name from wrapper
     */
    get existingDocumentName() {
        return this.existingDocumentInfo?.documentName || '';
    }
    
    /**
     * Get existing document preview URL from wrapper
     */
    get existingDocumentPreviewUrl() {
        return this.existingDocumentInfo?.previewUrl || '';
    }
    
    /**
     * Handle click on existing document link to open preview
     */
    handlePreviewExistingDocument(event) {
        event.preventDefault();
        if(this.existingDocumentPreviewUrl) {
            window.open(this.existingDocumentPreviewUrl, '_blank');
        }
    }
    /**
     * AC1, AC2: Handle checkbox change event
     * Send checkbox state to parent component
     */
    handleCheck(event) {
        this.isChecked = event.target.checked;
        console.log(this.isChecked);
        
        // AC2, AC3: Send checked true/false to parent component
        this.dispatchEvent(new CustomEvent('checkedchange', {
            detail: {
                checked: this.isChecked
            }
        }));
        
        // AC3: If unchecked, clear uploaded files
        if (!this.isChecked) {
            this.handleRemoveFile();
        }
    }

    /**
     * AC2: Handle file selection and encoding to base64
     * Store file data in documentChecklists for DMS upload
     */
    openfileUpload(event) {
        this.disableUpload = true;
        this.disableButton = false;
        const file = event.target.files[0];
        const fileSize = file.size;
        console.log('fileSize ',fileSize );
        console.log('file ',file );
        
        // Read file and convert to base64 for DMS upload
        let reader = new FileReader()
            reader.onload = () => {
                this.documentChecklists[0].Content_Type__c = reader.result.split(',')[0].split(":")[1].split(";")[0];
                this.documentChecklists[0].filename = file.name.split('.')[0];
                this.documentChecklists[0].base64 = reader.result.split(',')[1];
                this.documentChecklists[0].fileUploaded = true;
                this.uploadedFileName = this.documentChecklists[0].filename;

                // AC2: Notify parent after file is loaded and ready for upload
                this.dispatchEvent(new CustomEvent('documentuploaded', {
                    detail: this.documentChecklists
                }));
            }
            reader.readAsDataURL(file)
    }
    
    /**
     * AC: Handle file removal by user
     * Clear all uploaded file data and reset component state
     * Notify parent component of removal
     */
    handleRemoveFile() {
        // Clear the uploaded file data
        this.uploadedFileName = null;
        this.disableUpload = false;
        
        // Reset the documentChecklists array
        this.documentChecklists[0] = {
            rownumber: 1,
            filename: '',
            isInitialStage: true,
            View_Document__c: false,
            Content_Type__c: null,
            base64: null,
            fileUploaded: false
        };
        
        // Clear the file input
        const fileInput = this.template.querySelector('lightning-input[type="file"]');
        if (fileInput) {
            fileInput.value = '';
        }
        
        // Notify parent that document has been removed
        this.dispatchEvent(new CustomEvent('documentremoved', {
            detail: {
                checked: this.isChecked
            }
        }));
        
        console.log('File removed successfully');
    }

    handleDealerRecommendationChange(event){
        this.dealerRecomended = event.detail.value;
        // AC2: Notify parent on change
            this.dispatchEvent(new CustomEvent('checkedchange', {
                detail: {
                    value: this.dealerRecomended
                }
            }));
    }
}