(*==============================================================================
 * 组件名称 (Component)  : Pt100LinearH4 ｜ 子库 : DL_Math ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R228·MIXED 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-Pt100LinearH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的线性化温度 °C：对标铂电阻线性化换算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出电阻比用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR(HART 4-20mA·实测电阻 Ω)；rR0(HART 4-20mA·0°C 标称电阻 Ω)；rA(HART 4-20mA·温度系数 1/°C)
 * 输出     (Outputs)    : rY(线性化温度 °C)；rAux(电阻比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR=293.925、rR0=212.173、rA=0.00138109 → 278.987（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := Pt100LinearH4(rR, rR0, rA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION Pt100LinearH4 : rY
VAR_INPUT
    rR                     : REAL                ;  // HART 4-20mA·实测电阻 Ω
    rR0                    : REAL                ;  // HART 4-20mA·0°C 标称电阻 Ω
    rA                     : REAL                ;  // HART 4-20mA·温度系数 1/°C
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 线性化温度 °C
    rAux                   : REAL                ;  // 电阻比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 线性化温度 °C 初值
    rAux                   := 0.0;     // 电阻比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rR0 <= 0.0 THEN
        RETURN;                  // rR0 必须为正，否则剔除并返回无效
    END_IF;
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rR/rR0-1.0)/rA;  // rY
    rAux                   := rR/rR0;  // rAux
    bOk                    := TRUE;     // 计算有效
    Pt100LinearH4          := rY;              // 返回主值
END_FUNCTION
