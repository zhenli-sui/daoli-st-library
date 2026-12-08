(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Arinc429FrameLabelDecode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   ARINC 429 32 位字拆分：标签、SDI、19 位数据与 SSM。
 *   按两个字各 16 位输入还原字段，按 SSM 判定数据有效性类型
 *   （BCD/BNR/离散/故障），供航电总线采集卡使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ARINC 429 字格式（bit1-8 标签、9-10 SDI、11-29 数据、30-31 SSM、32 奇校验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 两个半字各 0..65535；SSM 0..3
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nHalf1            : INT ｜ bit1..16
// [IN] nHalf2            : INT ｜ bit17..32
// [OUT] nLabel            : INT ｜ 标签 0..255
// [OUT] nSdi              : INT ｜ 源/目的标识 0..3
// [OUT] nData             : INT ｜ 19 位数据 0..524287
// [OUT] nSsm              : INT ｜ 符号状态 0..3
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: label=h1 MOD 256；sdi=(h1/256) MOD 4；data=h1/512+(h2 MOD 8192)*32；ssm=(h2/8192) MOD 4
// 调用示例 / usage:
//   bOk := FC_DL_Arinc429FrameLabelDecode(16#0A21, 16#3C40, nLbl, nSdi, nDat, nSsm);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Arinc429FrameLabelDecode : BOOL
VAR_INPUT
        nHalf1 : INT ;  // bit1..16
        nHalf2 : INT ;  // bit17..32

END_VAR
VAR_OUTPUT
        nLabel : INT  ;  // 标签
        nSdi   : INT  ;  // SDI
        nData  : INT  ;  // 数据 19 位
        nSsm   : INT  ;  // SSM
        bOk    : BOOL ;  // 参数合法

END_VAR
VAR
        nLow5 : INT ;  // 数据低 5 位
END_VAR
        nLabel := 0;
        nSdi := 0;
        nData := 0;
        nSsm := 0;
        bOk := FALSE;
        IF (nHalf1 < 0) OR (nHalf1 > 65535) THEN
            RETURN;
        END_IF;
        IF (nHalf2 < 0) OR (nHalf2 > 65535) THEN
            RETURN;
        END_IF;
        (* 标签 8 位 + SDI 2 位落在第 1 半字 *)
        nLabel := nHalf1 MOD 256;
        nSdi := (nHalf1 / 256) MOD 4;
        (* 数据 19 位跨半字：第 1 半字剩余 5 位为低位 *)
        nLow5 := nHalf1 / 512;
        nData := nLow5 + (nHalf2 MOD 8192) * 32;
        nSsm := (nHalf2 / 8192) MOD 4;
        bOk := TRUE;
        FC_DL_Arinc429FrameLabelDecode := bOk;
END_FUNCTION
