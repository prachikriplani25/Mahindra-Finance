import { LightningElement } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import pdf_Make from '@salesforce/resourceUrl/PDF_Make';
import vfsFonts from '@salesforce/resourceUrl/VFSFonts';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
    
export default class PasswordProtectedPDF extends LightningElement {
    scriptInitialized = false;
    showButton = false;

    renderedCallback() {
        if (this.scriptInitialized) {
            return;
        }
        this.scriptInitialized = true;

        Promise.all([
            loadScript(this, pdf_Make),
            loadScript(this, vfsFonts),
        ]).then(() => {
            this.showButton = true;
        })
        .catch(error => {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error loading Script',
                    message: error.message,
                    variant: 'error'
                })
            );
        });
    }

    generatePDF() {
        console.log('hello');
        var dd = {
            userPassword: '123',
            ownerPassword: '123456',
            permissions: {
                printing: 'highResolution', //'lowResolution'
                modifying: false,
                copying: false,
                annotating: true,
                fillingForms: true,
                contentAccessibility: true,
                documentAssembly: true
            },

            content: [
                'pdfmake (since it\'s based on pdfkit) supports JPEG and PNG format',
                'If no width/height/fit is provided, image original size will be used',
                // Warning! Make sure to copy this definition and paste it to an
                // external text editor, as the online AceEditor has some troubles
                // with long dataUrl lines and the following image values look like
                // they're empty.
                'Images can be also provided in dataURL format...'
            ]
        };
        console.log('hello 2');
        const { pdfMake } = window.pdfMake;
        pdfMake.createPdf(dd).open();
        console.log('hello 3');
    }
}