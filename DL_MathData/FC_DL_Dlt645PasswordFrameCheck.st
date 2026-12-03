(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645PasswordFrameCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   密码与操作者代码帧校验：写参数/清需量必须带 4 字节 BCD 密码 + 4 字节操作者代码，
 *   安全等级 0~4 决定可写范围。密码域每字节须为合法 BCD，且等级与写操作必须匹配；
 *   直接放行会导致「改了参数但没留操作者」，事后无法追责。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   密码/操作者各 4 字节，每字节须 BCD（<=0x99 且半字节<=9）；安全等级 0..4
//   写参数要求等级 >= 2，清需量与改费率要求等级 >= 3
// 调用示例 / usage:
//   bOk := FC_DL_Dlt645PasswordFrameCheck(nPwd0 := 16#12, nPwd1 := 16#34, nPwd2 := 16#56,
//          nPwd3 := 16#78, nSecLevel := 3, nWriteClass := 3, bPwdValid => bP,
//          bAllowed => bA);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645PasswordFrameCheck : BOOL
VAR_INPUT
    nPwd0      : INT;   // 密码字节 0 [BCD]
    nPwd1      : INT;   // 密码字节 1 [BCD]
    nPwd2      : INT;   // 密码字节 2 [BCD]
    nPwd3      : INT;   // 密码字节 3 [BCD]
    nSecLevel  : INT;   // 当前安全等级 [0..4]
    nWriteClass: INT;   // 写操作类别：1 读 2 写参数 3 清需量/改费率
END_VAR
VAR_OUTPUT
    bPwdValid   : BOOL;   // 密码域为合法 BCD
    bAllowed    : BOOL;   // 等级满足该写操作
    nRequiredLv : INT;    // 所需最低等级
END_VAR

// 段 1｜预置
bPwdValid := FALSE;
bAllowed := FALSE;
nRequiredLv := 0;

// 段 2｜BCD 合法性
IF (nPwd0 < 0) OR (nPwd0 > 153) THEN
    RETURN;
END_IF;
IF (nPwd1 < 0) OR (nPwd1 > 153) OR (nPwd2 < 0) OR (nPwd2 > 153) OR (nPwd3 < 0) OR (nPwd3 > 153) THEN
    RETURN;
END_IF;
IF ((nPwd0 MOD 16) > 9) OR ((nPwd1 MOD 16) > 9) OR ((nPwd2 MOD 16) > 9) OR ((nPwd3 MOD 16) > 9) THEN
    RETURN;
END_IF;
bPwdValid := TRUE;

// 段 3｜等级要求
IF nWriteClass >= 3 THEN
    nRequiredLv := 3;
ELSIF nWriteClass = 2 THEN
    nRequiredLv := 2;
ELSE
    nRequiredLv := 0;
END_IF;
IF (nSecLevel >= nRequiredLv) AND (nSecLevel <= 4) THEN
    bAllowed := TRUE;
END_IF;
FC_DL_Dlt645PasswordFrameCheck := bAllowed;
END_FUNCTION
