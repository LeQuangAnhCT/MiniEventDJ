const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('src/renderer.js', 'utf8');
const code = source.slice(source.indexOf('const mp3Edit ='), source.indexOf('function goToQueue()'));
class AudioMock { constructor() { this.currentTime = 0; this.paused = true; } addEventListener() {} pause() { this.paused = true; } async play() { this.paused = false; } }
const context = { Vue:{reactive:x=>x,nextTick:fn=>fn()}, Audio:AudioMock, window:{addEventListener(){},dj:{}}, document:{getElementById(){return null}}, nameOf:()=>'', readTrackDuration:()=>0, fileUrl:x=>x, toast(){}, addToLibrary(){} };
vm.createContext(context); vm.runInContext(code + '\nthis.edit = mp3Edit;', context);
context.edit.duration = 100; context.edit.start = 0; context.edit.end = 100;
const target = { getBoundingClientRect:()=>({left:10,width:200}), setPointerCapture(){}, hasPointerCapture:()=>false };
const event = (x, targetMarker = null) => ({button:0,pointerId:7,clientX:x,currentTarget:target,target:{closest:()=>targetMarker ? {dataset:{marker:targetMarker}} : null},preventDefault(){}});
context.beginMp3WaveDrag(event(50,'start')); context.moveMp3WaveDrag(event(90));
assert.equal(context.edit.start,40); assert.equal(context.edit.end,100);
context.endMp3WaveDrag(event(90));
context.beginMp3WaveDrag(event(170,'end')); context.endMp3WaveDrag(event(150));
assert.equal(context.edit.end,70); assert.equal(context.validMp3Range(),true);
context.edit.start=80; assert.equal(context.validMp3Range(),false);
console.log('mp3-editor: OK');
