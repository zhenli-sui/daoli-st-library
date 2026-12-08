(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpSapFrameClassify
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   PROFIBUS DP 的 SAP（服务访问点）分类：按 SAP 值把电报归到
 *   参数化 / 配置 / 诊断 / 全局控制 / 周期数据 / 用户自定义六类。
 *   SAP 判错会导致"把参数化报文当周期数据解"，表现为从站一直不进入数据交换。

 * 溯源 (Origin)         : 道莅自研 · 依据 PI PROFIBUS DP 规范默认 SAP 分配（54~58 为默认 SAP，0~48 为用户自定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : SAP 1 字节；输出类别与是否默认 SAP
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bySap     : BYTE                   ｜ SAP 值
// [OUT ] nSap      : INT                    ｜ 数值化 SAP
// [OUT ] nClass    : INT                    ｜ 1 诊断 2 参数化 3 配置 4 全局控制 5 周期数据 6 用户
// [OUT ] bDefault  : BOOL                   ｜ TRUE = 落在默认 SAP 区
// [OUT ] bCyclic   : BOOL                   ｜ TRUE = 周期数据交换类
// 计算口径 / formula:
//   0x36=54 诊断；0x37=55 参数化；0x38=56 配置；0x39=57 全局控制；
//   0x3A=58 数据；0x3C/0x3D/0x3E 亦为数据交换；0~0x30 用户自定义
// 调用示例 / usage:
//   nC := FC_DL_DpSapFrameClassify(bySap := 16#37,
//           nSap => nS, nClass => nC, bDefault => bD, bCyclic => bCy);
//     // 55 → 参数化类
// 扫描周期 / scan: 每次收到请求/响应帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpSapFrameClassify : INT
VAR_INPUT
    bySap: BYTE;       // SAP 值
END_VAR
VAR_OUTPUT
    nSap    : INT;     // SAP 数值
    nClass  : INT;     // 类别
    bDefault: BOOL;    // 默认区
    bCyclic : BOOL;    // 周期数据
END_VAR
VAR CONSTANT
    DL_U_MAX : INT := 48;
END_VAR

nClass := 0;
bDefault := FALSE;
bCyclic := FALSE;
nSap := BYTE_TO_INT(bySap);

// 段 1｜默认 SAP 分类
IF nSap = 54 THEN
    nClass := 1;
    bDefault := TRUE;
ELSIF nSap = 55 THEN
    nClass := 2;
    bDefault := TRUE;
ELSIF nSap = 56 THEN
    nClass := 3;
    bDefault := TRUE;
ELSIF nSap = 57 THEN
    nClass := 4;
    bDefault := TRUE;
ELSIF nSap >= 58 AND nSap <= 62 THEN
    nClass := 5;
    bDefault := TRUE;
    bCyclic := TRUE;
ELSIF nSap <= DL_U_MAX THEN
    nClass := 6;
ELSE
    nClass := 0;
END_IF;
FC_DL_DpSapFrameClassify := nClass;

END_FUNCTION
