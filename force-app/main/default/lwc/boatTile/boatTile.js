import { LightningElement,api } from 'lwc';
const TILE_WRAPPER_SELECTED_CLASS = 'selected';
const TILE_WRAPPER_UNSELECTED_CLASS = 'tile';

// imports
export default class BoatTile extends LightningElement {
    @api boat;
    @api selectedBoatId;
    
    
    // Getter for dynamically setting the background image for the picture
    get backgroundStyle() { 
      boaturl = this.boat.Picture__c;
      return `background-image:url(${boaturl})`;
    }
    
    // Getter for dynamically setting the tile class based on whether the
    // current boat is selected
    get tileClass() {
       if(this.selectedBoatId === this.boat.Id) {
          return TILE_WRAPPER_SELECTED_CLASS;
       }else{
         return TILE_WRAPPER_UNSELECTED_CLASS;
       }

     }
    
    
     selectBoat() {
      this.selectedBoatId = this.boat.Id;
        const boatselect = new CustomEvent('boatselect', {
            detail: {
                boatId: this.selectedBoatId
            }
        });
        this.dispatchEvent(boatselect);
     }
  }