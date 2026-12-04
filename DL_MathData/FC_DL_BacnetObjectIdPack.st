(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetObjectIdPack
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet 对象标识
 * 功能 (Function)       :
 *   打包 BACnet 对象标识：10 位对象类型 + 22 位实例号。整体 32 位无符号，
 *   但 ST 的 DINT 只有 31 位正数可用，直接乘 2^22 会在高类型号上溢出变负。
 *   故本组件按 16 位高/低字输出，位形与原值逐位一致，不需要实数中转。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 12.4 节
 *                         （BACnetObjectIdentifier 编码：10 位类型 + 22 位实例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 高字含 10 位类型（左移 6）+ 实例高 6 位；低字为实例低 16 位
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nObjType  : 对象类型 [0..1023]（0 模拟输入、1 模拟输出、2 模拟值、3 二进制输入…）
//   nInstance : 实例号 [0..4194303]
// 计算口径 / formula:
//   id = type * 2^22 + instance
//   hi = type*64 + instance/65536 ；lo = instance MOD 65536
// 调用示例 / usage:
//   bOk := FC_DL_BacnetObjectIdPack(nObjType := 2, nInstance := 1001,
//           nHi => nHi, nLo => nLo, nBackInst => nInst);
// 扫描周期 / 组帧或解析时调用（事件触发）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetObjectIdPack : BOOL
VAR_INPUT
    nObjType  : INT;    // [0..1023]
    nInstance : DINT;   // [0..4194303]
END_VAR
VAR_OUTPUT
    nHi       : INT;    // 高 16 位（0..65535）
    nLo       : INT;    // 低 16 位（0..65535）
    nBackType : INT;    // 回读类型
    nBackInst : DINT;   // 回读实例
END_VAR
VAR
    nT : DINT;
END_VAR

// 段 1｜预置
nHi := 0;
nLo := 0;
nBackType := 0;
nBackInst := 0;

// 段 2｜守卫
IF (nObjType < 0) OR (nObjType > 1023) THEN
    FC_DL_BacnetObjectIdPack := FALSE;
    RETURN;
END_IF;
IF (nInstance < 0) OR (nInstance > 4194303) THEN
    FC_DL_BacnetObjectIdPack := FALSE;
    RETURN;
END_IF;

// 段 3｜拆分
nLo := DINT_TO_INT(nInstance MOD 65536);
nHi := nObjType * 64 + DINT_TO_INT(nInstance / 65536);

// 段 4｜回读自校验（组包错误在本地暴露，不要留到总线上）
nBackType := nHi / 64;
nBackInst := (nHi MOD 64) * 65536 + nLo;
IF (nBackType <> nObjType) OR (nBackInst <> nInstance) THEN
    FC_DL_BacnetObjectIdPack := FALSE;
    RETURN;
END_IF;
FC_DL_BacnetObjectIdPack := TRUE;
END_FUNCTION
