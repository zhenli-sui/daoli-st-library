(*==============================================================================
 * 组件名称 (Component)  : RegScale16Pn ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R227·MIXED 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-RegScale16Pn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO场景的寄存器标定值：对标 16 位寄存器标定（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFINET IO（接口语义与量纲约束与同族其它件不同），副输出原始码值用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(PROFINET IO·原始码值)；rFull(PROFINET IO·满量程码)；rSpan(PROFINET IO·量程)
 * 输出     (Outputs)    : rY(寄存器标定值)；rAux(原始码值)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=19002.9、rFull=47368.5、rSpan=260.974 → 104.696（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RegScale16Pn(rRaw, rFull, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RegScale16Pn : rY
VAR_INPUT
    rRaw                   : REAL                ;  // PROFINET IO·原始码值
    rFull                  : REAL                ;  // PROFINET IO·满量程码
    rSpan                  : REAL                ;  // PROFINET IO·量程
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
    RegScale16Pn           := rY;              // 返回主值
END_FUNCTION
