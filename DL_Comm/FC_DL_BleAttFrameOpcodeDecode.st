(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BleAttFrameOpcodeDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   BLE ATT 协议数据单元操作码归类。
 *   按操作码的奇偶性与特例（写命令、通知、指示）判定请求/响应/命令/通知四类，
 *   并给出是否携带属性句柄，供 BLE 采集网关做过白名单过滤。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Bluetooth Core ATT PDU 操作码表（请求奇数、响应偶数、命令与通知特例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 操作码 1..255
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nOpcode           : INT ｜ ATT 操作码 0x01..0x1E / 0x52
// [OUT] nClass            : INT ｜ 0 请求 1 响应 2 命令 3 通知 4 指示 9 未知
// [OUT] bHasHandle        : BOOL ｜ 含属性句柄
// [OUT] bNeedAck          : BOOL ｜ 需对端确认
// 计算口径 / formula: 0x52 命令；0x1B 通知；0x1D 指示；其余奇数为请求、偶数为响应
// 调用示例 / usage:
//   nCls := FC_DL_BleAttFrameOpcodeDecode(16#0A, bH, bAck);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BleAttFrameOpcodeDecode : INT
VAR_INPUT
        nOpcode : INT ;  // 操作码

END_VAR
VAR_OUTPUT
        nClass    : INT  ;  // 分类
        bHasHandle: BOOL ;  // 含句柄
        bNeedAck  : BOOL ;  // 需确认

END_VAR
VAR
        nOdd : INT ;  // 奇偶标志
END_VAR
        nClass := 9;
        bHasHandle := FALSE;
        bNeedAck := FALSE;
        IF (nOpcode < 1) OR (nOpcode > 255) THEN
            FC_DL_BleAttFrameOpcodeDecode := 9;
            RETURN;
        END_IF;
        (* 写命令无响应，通知无需确认，指示需要确认 *)
        IF nOpcode = 16#52 THEN
            nClass := 2;
            bHasHandle := TRUE;
            bNeedAck := FALSE;
            FC_DL_BleAttFrameOpcodeDecode := nClass;
            RETURN;
        END_IF;
        IF nOpcode = 16#1B THEN
            nClass := 3;
            bHasHandle := TRUE;
            bNeedAck := FALSE;
            FC_DL_BleAttFrameOpcodeDecode := nClass;
            RETURN;
        END_IF;
        IF nOpcode = 16#1D THEN
            nClass := 4;
            bHasHandle := TRUE;
            bNeedAck := TRUE;
            FC_DL_BleAttFrameOpcodeDecode := nClass;
            RETURN;
        END_IF;
        nOdd := nOpcode MOD 2;
        IF nOdd = 1 THEN
            nClass := 0;
            bNeedAck := TRUE;
        ELSE
            nClass := 1;
        END_IF;
        (* 0x01/0x02 为 MTU 交换，不带句柄 *)
        IF (nOpcode > 2) THEN
            bHasHandle := TRUE;
        END_IF;
        FC_DL_BleAttFrameOpcodeDecode := nClass;
END_FUNCTION
