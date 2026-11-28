const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('desktop', {
  platform: process.platform,
  openExternal: (url) => ipcRenderer.invoke('open-external', url)
});
