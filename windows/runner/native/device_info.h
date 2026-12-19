#pragma once
#include <windows.h>
#include <cfgmgr32.h>
#include <initguid.h>
#include <devpkey.h>
#include <string>
// Query only these local properties. No persistent hardware identifier is stored.
struct DeviceInfo {
  std::wstring name, driver, version;
  explicit DeviceInfo(HANDLE h) {
    if (!h) return;
    wchar_t path[2048]{}, instance[2048]{};
    UINT length = 2048;
    DEVPROPTYPE type{};
    if (GetRawInputDeviceInfoW(h, RIDI_DEVICENAME, path, &length) == UINT(-1)) return;
    ULONG bytes = sizeof(instance);
    if (CM_Get_Device_Interface_PropertyW(path, &DEVPKEY_Device_InstanceId, &type,
                                          reinterpret_cast<PBYTE>(instance), &bytes,
                                          0) != CR_SUCCESS)
      return;
    DEVINST node{};
    if (CM_Locate_DevNodeW(&node, instance, CM_LOCATE_DEVNODE_NORMAL) != CR_SUCCESS) return;
    auto property = [&](const DEVPROPKEY& key) {
      wchar_t value[1024]{};
      ULONG size = sizeof(value);
      if (CM_Get_DevNode_PropertyW(node, &key, &type, reinterpret_cast<PBYTE>(value), &size, 0) !=
              CR_SUCCESS ||
          type != DEVPROP_TYPE_STRING)
        return std::wstring{};
      return std::wstring(value);
    };
    name = property(DEVPKEY_Device_FriendlyName);
    if (name.empty()) name = property(DEVPKEY_Device_DeviceDesc);
    driver = property(DEVPKEY_Device_Service);
    version = property(DEVPKEY_Device_DriverVersion);
  }
};
