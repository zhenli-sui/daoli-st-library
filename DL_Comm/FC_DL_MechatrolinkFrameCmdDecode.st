(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MechatrolinkFrameCmdDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   MECHATROLINK-III 命令码段归类。
 *   按命令码高字节划入系统/参数/监视/运动/扩展五段，
 *   并给出是否周期通信命令，供主站命令分派。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MECHATROLINK-III 命令码分段惯例（0x00 系统、0x01 参数、0x02 监视、0x03 运动、0x04+ 扩展）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 命令码 0..32767
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nCmd              : INT ｜ 命令码
// [OUT] nFamily           : INT ｜ 1 系统 2 参数 3 监视 4 运动 5 扩展
// [OUT] bCyclic           : BOOL ｜ 周期通信命令
// [OUT] bKnown            : BOOL ｜ 已定义段
// 计算口径 / formula: hi=cmd/256；0→1 1→2 2→3 3→4 其他→5；运动段为周期命令
// 调用示例 / usage:
//   nFam := FC_DL_MechatrolinkFrameCmdDecode(16#03E1, bCyc, bKn);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MechatrolinkFrameCmdDecode : INT
VAR_INPUT
        nCmd : INT ;  // 命令码

END_VAR
VAR_OUTPUT
        nFamily : INT  ;  // 段号
        bCyclic : BOOL ;  // 周期命令
        bKnown  : BOOL ;  // 已定义

END_VAR
VAR
        nHi : INT ;  // 高字节
END_VAR
        nFamily := 5;
        bCyclic := FALSE;
        bKnown := FALSE;
        IF (nCmd < 0) OR (nCmd > 32767) THEN
            FC_DL_MechatrolinkFrameCmdDecode := 0;
            RETURN;
        END_IF;
        nHi := nCmd / 256;
        IF nHi = 0 THEN
            nFamily := 1;
            bKnown := TRUE;
        ELSIF nHi = 1 THEN
            nFamily := 2;
            bKnown := TRUE;
        ELSIF nHi = 2 THEN
            nFamily := 3;
            bKnown := TRUE;
        ELSIF nHi = 3 THEN
            nFamily := 4;
            bKnown := TRUE;
            (* 运动段命令按周期节拍收发，属周期通信 *)
            bCyclic := TRUE;
        ELSIF nHi = 4 THEN
            nFamily := 5;
            bKnown := TRUE;
        END_IF;
        FC_DL_MechatrolinkFrameCmdDecode := nFamily;
END_FUNCTION
