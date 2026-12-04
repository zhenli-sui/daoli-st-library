(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetApduTypeClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet APDU
 * 功能 (Function)       :
 *   解析 APDU 首字节：高 4 位类型、bit4 分段标志、低 3 位最大分段数，
 *   并取出第二字节的 invoke ID。invoke ID 是请求/应答配对键，取错会让
 *   "确认服务"永远配不上对，表现为上位机周期性重发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 20.1 节
 *                         （APDU 类型编码、分段标志、invoke ID 位置）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nType 0 确认请求 1 非确认请求 2 简单应答 3 复杂应答
 *                         4 分段应答 5 错误 6 拒绝 7 中止
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nB0 : APDU 首字节 ；nB1 : 第二字节（invoke ID）
//   bServer : 方向，TRUE 表示本端是服务端（用于判"是否应回包"）
// 计算口径 / formula:
//   type = nB0 / 16 ；seg = (nB0 AND 8) <> 0 ；maxSeg = nB0 AND 7
// 调用示例 / usage:
//   bOk := FC_DL_BacnetApduTypeClassify(nB0 := 0x00, nB1 := 7,
//           nType => nType, nInvokeId => nId, bConfirmed => bConf);
// 扫描周期 / 每收到一个 APDU 调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetApduTypeClassify : BOOL
VAR_INPUT
    nB0     : INT;    // APDU 首字节 [0..255]
    nB1     : INT;    // 第二字节 [0..255]
    bServer : BOOL;   // 本端为服务端
END_VAR
VAR_OUTPUT
    nType      : INT;    // 0..7
    bSegmented : BOOL;   // 分段
    bConfirmed : BOOL;   // 确认服务请求
    bNeedReply : BOOL;   // 本端应回复
    nMaxSegs   : INT;    // 可接受最大分段数 [0..7]
    nInvokeId  : INT;    // 调用标识 [0..255]
END_VAR

// 段 1｜预置
nType := 0;
bSegmented := FALSE;
bConfirmed := FALSE;
bNeedReply := FALSE;
nMaxSegs := 0;
nInvokeId := 0;

// 段 2｜守卫
IF (nB0 < 0) OR (nB0 > 255) OR (nB1 < 0) OR (nB1 > 255) THEN
    FC_DL_BacnetApduTypeClassify := FALSE;
    RETURN;
END_IF;

// 段 3｜拆位
nType := nB0 / 16;
bSegmented := (nB0 AND 8) <> 0;
nMaxSegs := nB0 AND 7;
nInvokeId := nB1;

// 段 4｜语义派生
IF nType = 0 THEN
    bConfirmed := TRUE;
    bNeedReply := bServer;
ELSIF nType = 1 THEN
    bNeedReply := FALSE;   // 非确认请求一律不回
ELSIF nType = 3 THEN
    bNeedReply := bServer; // 复杂应答仍需回简单 ACK
END_IF;
FC_DL_BacnetApduTypeClassify := TRUE;
END_FUNCTION
