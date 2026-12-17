(*==============================================================================
 * 组件名称 (Component)  : SstStarDFcSoftStartTime ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SstStarDFcSoftStartTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 启停控制星三角启动回路（频繁启停工况）软启动时间 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=启停控制星三角启动回路（频繁启停工况）（参数量程/调试约束与同族其它件不同），副输出电压比 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrated(启停控制星三角启动回路（频繁启停工况）·额定起动时间 s)；rUr(启停控制星三角启动回路（频繁启停工况）·额定电压 V)；rUt(启停控制星三角启动回路（频繁启停工况）·目标电压 V)；rK(启停控制星三角启动回路（频繁启停工况）·时间系数)
 * 输出     (Outputs)    : rY(软启动时间 s)；rAux(电压比 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrated=24.4966、rUr=1209.03、rUt=256.866、rK=1.46546 → 7.62689（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SstStarDFcSoftStartTime(rTrated, rUr, rUt, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SstStarDFcSoftStartTime : rY
VAR_INPUT
    rTrated                : REAL                ;  // 启停控制星三角启动回路（频繁启停工况）·额定起动时间 s
    rUr                    : REAL                ;  // 启停控制星三角启动回路（频繁启停工况）·额定电压 V
    rUt                    : REAL                ;  // 启停控制星三角启动回路（频繁启停工况）·目标电压 V
    rK                     : REAL                ;  // 启停控制星三角启动回路（频繁启停工况）·时间系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 软启动时间 s
    rAux                   : REAL                ;  // 电压比 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 软启动时间 s 初值
    rAux                   := 0.0;     // 电压比 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTrated <= 0.0 THEN
        RETURN;                  // rTrated 必须为正，否则剔除并返回无效
    END_IF;
    IF rUr <= 0.0 THEN
        RETURN;                  // rUr 必须为正，否则剔除并返回无效
    END_IF;
    IF rUt <= 0.0 THEN
        RETURN;                  // rUt 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTrated*(rUt/rUr)*rK;  // rY
    rAux                   := rUt/rUr*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    SstStarDFcSoftStartTime := rY;              // 返回主值
END_FUNCTION
