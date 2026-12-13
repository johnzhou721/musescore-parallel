//==============================================
//  Reset Parallel Check Markings for MuseScore 4
//  Resets note colors and deletes warning text
//==============================================

import QtQuick 2.15
import MuseScore 3.0

MuseScore {
      menuPath: "Plugins.Proof Reading.Reset Parallel Check Markings"
      description: "Resets note colors to black and removes all parallel warning text labels."
      version: "1.3"
      requiresScore: true
      title: "Reset Parallel Check Markings"
      categoryCode: "composing-arranging-tools"

      onRun: {
            if (typeof curScore === 'undefined' || curScore === null) {
                  console.log("Error: No score found");
                  Qt.quit();
                  return;
            }

            curScore.startCmd();

            var cursor = curScore.newCursor();
            cursor.track = 0;
            cursor.rewind(0);

            var segment = cursor.segment;
            var elementsToDelete = [];

            // Traverse all segments across the score
            while (segment) {
                  // Check for staff text annotations attached to segments
                  var annotations = segment.annotations;
                  if (annotations) {
                        for (var a = 0; a < annotations.length; a++) {
                              var ann = annotations[a];
                              if (ann && ann.type === Element.STAFF_TEXT) {
                                    var txt = ann.text;
                                    if (txt === "parallel 5th" || txt === "hidden 5th" || 
                                        txt === "parallel 8th" || txt === "hidden 8th") {
                                          elementsToDelete.push(ann);
                                    }
                              }
                        }
                  }

                  // Reset chord note colors back to black across all tracks
                  for (var track = 0; track < curScore.ntracks; track++) {
                        var el = segment.elementAt(track);
                        if (el && el.type === Element.CHORD) {
                              var notes = el.notes;
                              for (var n = 0; n < notes.length; n++) {
                                    notes[n].color = "#000000";
                              }
                        }
                  }
                  segment = segment.next;
            }

            // Safely delete collected warning text elements using global removeElement()
            for (var i = 0; i < elementsToDelete.length; i++) {
                  removeElement(elementsToDelete[i]);
            }

            curScore.endCmd();
            
            if (typeof curScore.setLayout === "function") {
                  curScore.setLayout();
            }

            console.log("=== Reset Complete: Colors cleared and " + elementsToDelete.length + " warning labels removed ===");
            Qt.quit();
      }
}