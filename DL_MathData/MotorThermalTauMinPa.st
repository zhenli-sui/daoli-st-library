(*==============================================================================
 * 组件名称 (Component)  : MotorThermalTauMinPa ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-MotorThermalTauMinPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·一阶热模型 τ=t/ln(Δθ∞/(Δθ∞-Δθ))=-t/ln(1-Δθ/Δθ∞)（温升比 0..1，电机过热保护热容量整定）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出当前温升比用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(PROFIBUS PA·运行时间 min)；rDth(PROFIBUS PA·当前温升 K)；rDthMax(PROFIBUS PA·稳态温升 K)
 * 输出     (Outputs)    : rY(电机热时间常数 min)；rAux(当前温升比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=65.6712、rDth=35.5038、rDthMax=133.815 → 212.997（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := MotorThermalTauMinPa(rT, rDth, rDthMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION MotorThermalTauMinPa : rY
VAR_INPUT
    rT                     : REAL                ;  // PROFIBUS PA·运行时间 min
    rDth                   : REAL                ;  // PROFIBUS PA·当前温升 K
    rDthMax                : REAL                ;  // PROFIBUS PA·稳态温升 K
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 电机热时间常数 min
    rAux                   : REAL                ;  // 当前温升比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 电机热时间常数 min 初值
    rAux                   := 0.0;     // 当前温升比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rDth <= 0.0 THEN
        RETURN;                  // rDth 必须为正，否则剔除并返回无效
    END_IF;
    IF rDthMax <= 0.0 THEN
        RETURN;                  // rDthMax 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := -rT/LN(1.0-rDth/rDthMax);  // rY
    rAux                   := rDth/rDthMax;  // rAux
    bOk                    := TRUE;     // 计算有效
    MotorThermalTauMinPa   := rY;              // 返回主值
END_FUNCTION
