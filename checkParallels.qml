//==============================================
//  check for parallel 5ths/8ves v0.44 (MuseScore 4)
//  Copyright (C) 2015 Jörn Eichler (heuchi)
//  Updated for MuseScore 4 compatibility
//==============================================

import QtQuick 2.15
import MuseScore 3.0

MuseScore {
      menuPath: "Plugins.Proof Reading.Check for parallel 5ths/8ves"
      description: "Check for parallel fifths and octaves.\nMarks consecutive fifths and octaves and also ascending hidden parallels."
      version: "0.44"
      requiresScore: true
      title: "Check for Parallel 5ths/8ves"
      categoryCode: "composing-arranging-tools"

      property color colorFifth: "#ff6500"
      property color colorOctave: "#ff0050"
      property color colorHidden: "#a03500"

      property bool processAll: false
      property bool errorChords: false

      id: checkParallels

      function sgn(x) {
            if (x > 0) return 1;
            else if (x === 0) return 0;
            else return -1;
      }

      function markColor(note1, note2, col) {
            if (note1) note1.color = col;
            if (note2) note2.color = col;
      }

      function markText(note1, note2, msg, col, trck, tick) {
            markColor(note1, note2, col);
            var myText = newElement(Element.STAFF_TEXT);
            myText.text = msg;
            myText.offsetY = 1;
            
            var cursor = curScore.newCursor();
            cursor.rewind(0);
            cursor.track = trck;
            while (cursor.tick < tick) {
                  cursor.next();
            }
            cursor.add(myText);
      }

      onRun: {
            console.log("=== Start checking parallels ===");
            if (typeof curScore === 'undefined' || curScore === null) {
                  console.log("Error: No score found");
                  Qt.quit();
                  return;
            }

            curScore.startCmd();

            var startStaff;
            var endStaff;
            var endTick;

            var cursor = curScore.newCursor();
            cursor.rewind(1);
            if (!cursor.segment) {
                  console.log("No selection: processing whole score");
                  processAll = true;
                  startStaff = 0;
                  endStaff = curScore.nstaves;
            } else {
                  startStaff = cursor.staffIdx;
                  cursor.rewind(2);
                  endStaff = cursor.staffIdx + 1;
                  endTick = cursor.tick;
                  if (endTick === 0) {
                        endTick = curScore.lastSegment.tick + 1;
                  }
                  cursor.rewind(1);
                  console.log("Selection: Staves(" + startStaff + "-" + endStaff + ") Ticks(" + cursor.tick + "-" + endTick + ")");
            }

            var changed = [];
            var curNote = [];
            var prevNote = [];
            var curRest = [];
            var prevRest = [];
            var curTick = [];
            var prevTick = [];

            var foundParallels = 0;
            var track;

            var startTrack = startStaff * 4;
            var endTrack = endStaff * 4;

            for (track = startTrack; track < endTrack; track++) {
                  curRest[track] = true;
                  prevRest[track] = true;
                  changed[track] = false;
                  curNote[track] = 0;
                  prevNote[track] = 0;
                  curTick[track] = 0;
                  prevTick[track] = 0;
            }

            if (processAll) {
                  cursor.track = 0;
                  cursor.rewind(0);
            } else {
                  cursor.rewind(1);
            }

            var segment = cursor.segment;

            while (segment && (processAll || segment.tick < endTick)) {
                  for (track = startTrack; track < endTrack; track++) {
                        if (segment.elementAt(track)) {
                              if (segment.elementAt(track).type === Element.CHORD) {
                                    var notes = segment.elementAt(track).notes;

                                    if (notes.length > 1) {
                                          errorChords = true;
                                    }

                                    var note = notes[notes.length - 1];

                                    prevTick[track] = curTick[track];
                                    prevRest[track] = curRest[track];
                                    prevNote[track] = curNote[track];
                                    curRest[track] = false;
                                    curNote[track] = note;
                                    curTick[track] = segment.tick;
                                    changed[track] = true;
                              } else if (segment.elementAt(track).type === Element.REST) {
                                    if (!curRest[track]) {
                                          prevRest[track] = curRest[track];
                                          prevNote[track] = curNote[track];
                                          curRest[track] = true;
                                          changed[track] = false;
                                    }
                              } else {
                                    changed[track] = false;
                              }
                        } else {
                              changed[track] = false;
                        }
                  }

                  for (track = startTrack; track < endTrack; track++) {
                        var i;
                        if (changed[track] && (!prevRest[track])) {
                              var dir1 = sgn(curNote[track].pitch - prevNote[track].pitch);
                              if (dir1 === 0) continue;
                              for (i = track + 1; i < endTrack; i++) {
                                    if (changed[i] && (!prevRest[i])) {
                                          var dir2 = sgn(curNote[i].pitch - prevNote[i].pitch);
                                          if (dir1 === dir2) {
                                                var cint = curNote[track].pitch - curNote[i].pitch;
                                                var pint = prevNote[track].pitch - prevNote[i].pitch;
                                                
                                                if (Math.abs(cint % 12) === 7) {
                                                      if (cint === pint) {
                                                            foundParallels++;
                                                            markText(prevNote[track], prevNote[i], "parallel 5th", colorFifth, track, prevTick[track]);
                                                            markColor(curNote[track], curNote[i], colorFifth);
                                                      } else if (dir1 === 1 && Math.abs(pint) < Math.abs(cint)) {
                                                            foundParallels++;
                                                            markText(prevNote[track], prevNote[i], "hidden 5th", colorHidden, track, prevTick[track]);
                                                            markColor(curNote[track], curNote[i], colorHidden);
                                                      }
                                                }
                                                if (Math.abs(cint % 12) === 0) {
                                                      if (cint === pint) {
                                                            foundParallels++;
                                                            markText(prevNote[track], prevNote[i], "parallel 8th", colorOctave, track, prevTick[track]);
                                                            markColor(curNote[track], curNote[i], colorOctave);
                                                      } else if (dir1 === 1 && Math.abs(pint) < Math.abs(cint)) {
                                                            foundParallels++;
                                                            markText(prevNote[track], prevNote[i], "hidden 8th", colorHidden, track, prevTick[track]);
                                                            markColor(curNote[track], curNote[i], colorHidden);
                                                      }
                                                }
                                          }
                                    }
                              }
                        }
                  }
                  segment = segment.next;
            }

            curScore.endCmd();
            
            if (typeof curScore.setLayout === "function") {
                  curScore.setLayout();
            }

            console.log("=== Finished ===");
            console.log("Total parallels found: " + foundParallels);
            if (errorChords) {
                console.log("Notice: Multi-note chords detected; only top voices were checked.");
            }
            Qt.quit();
      }
}