(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartCmdFrameClassify
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 命令号分类：0~30 通用命令（读 PV/单位/量程等，各厂商必须实现）、
 *   32~107 常用命令（写量程/校准等）、128~253 设备专用、254/255 保留。
 *   分类决定"这条应答的数据长度能不能按固定长度切"——把设备专用命令
 *   当通用命令解析，是串口解析最常见的错位来源。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 通用命令与常用命令编号分配（HCF_SPEC-127 命令汇总表）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 命令号 1 字节；输出类别、是否只读、期望数据字节数档
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byCmd     : BYTE                   ｜ 命令号
// [OUT ] nClass     : INT                   ｜ 1 通用 2 常用 3 设备专用 4 保留 0 非法
// [IN  ] bWriteCmd  : BOOL                  ｜ 该命令是否为写类（由命令表给）
// [OUT ] bReadOnly  : BOOL                  ｜ TRUE = 只读命令
// [OUT ] nRespLenHint: INT                  ｜ 应答数据字节数提示档（0 未知）
// 计算口径 / formula:
//   0..30 通用；32..107 常用；128..253 设备专用；254/255 保留
//   通用命令的应答长度多为固定值，故给提示档 2 字节或 5 字节；其余返回 0（未知）
// 调用示例 / usage:
//   nC := FC_DL_HartCmdFrameClassify(byCmd := 16#0D, bWriteCmd := FALSE,
//           nClass => nCl, bReadOnly => bR, nRespLenHint => nL);
//     // 0x0D=13 读标签 → 通用命令，只读，长度提示 0
// 扫描周期 / scan: 每次组帧/解帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartCmdFrameClassify : INT
VAR_INPUT
    byCmd    : BYTE;   // 命令号
    bWriteCmd: BOOL;   // 是否写类
END_VAR
VAR_OUTPUT
    nClass     : INT;  // 类别
    bReadOnly  : BOOL; // 只读
    nRespLenHint: INT; // 长度提示
END_VAR
VAR CONSTANT
    DL_U_MAX : INT := 30;
    DL_C_MIN : INT := 32;
    DL_C_MAX : INT := 107;
    DL_D_MIN : INT := 128;
    DL_D_MAX : INT := 253;
END_VAR
VAR
    nCmd : INT;
END_VAR

nClass := 0;
bReadOnly := FALSE;
nRespLenHint := 0;
nCmd := BYTE_TO_INT(byCmd);

// 段 1｜类别
IF nCmd <= DL_U_MAX THEN
    nClass := 1;
ELSIF nCmd >= DL_C_MIN AND nCmd <= DL_C_MAX THEN
    nClass := 2;
ELSIF nCmd >= DL_D_MIN AND nCmd <= DL_D_MAX THEN
    nClass := 3;
ELSIF nCmd = 254 OR nCmd = 255 THEN
    nClass := 4;
ELSE
    nClass := 0;
END_IF;

// 段 2｜只读判定
IF NOT bWriteCmd THEN
    bReadOnly := TRUE;
END_IF;

// 段 3｜应答长度提示（仅通用命令里结构固定的少数给值，其余留 0 交给命令表）
IF nClass = 1 THEN
    IF nCmd = 0 OR nCmd = 1 OR nCmd = 2 OR nCmd = 3 THEN
        nRespLenHint := 2;
    ELSIF nCmd = 14 OR nCmd = 15 THEN
        nRespLenHint := 5;
    END_IF;
END_IF;
FC_DL_HartCmdFrameClassify := nClass;

END_FUNCTION
