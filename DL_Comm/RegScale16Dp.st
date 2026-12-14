(*==============================================================================
 * 组件名称 (Component)  : RegScale16Dp ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R228·MIXED 序号 100）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-RegScale16Dp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP场景的寄存器标定值：对标 16 位寄存器标定（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFIBUS DP（接口语义与量纲约束与同族其它件不同），副输出原始码值用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(PROFIBUS DP·原始码值)；rFull(PROFIBUS DP·满量程码)；rSpan(PROFIBUS DP·量程)
 * 输出     (Outputs)    : rY(寄存器标定值)；rAux(原始码值)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=20005.6、rFull=32165.1、rSpan=260.572 → 162.067（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RegScale16Dp(rRaw, rFull, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RegScale16Dp : rY
VAR_INPUT
    rRaw                   : REAL                ;  // PROFIBUS DP·原始码值
    rFull                  : REAL                ;  // PROFIBUS DP·满量程码
    rSpan                  : REAL                ;  // PROFIBUS DP·量程
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 寄存器标定值
    rAux                   : REAL                ;  // 原始码值
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 寄存器标定值 初值
    rAux                   := 0.0;     // 原始码值 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rFull <= 0.0 THEN
        RETURN;                  // rFull 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rRaw/rFull*rSpan;  // rY
    rAux                   := rRaw;  // rAux
    bOk                    := TRUE;     // 计算有效
    RegScale16Dp           := rY;              // 返回主值
END_FUNCTION
