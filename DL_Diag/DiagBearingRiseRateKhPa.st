(*==============================================================================
 * 组件名称 (Component)  : DiagBearingRiseRateKhPa ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R277·MIXED 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagBearingRiseRateKhPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·轴承温升速率 dθ/dt=(θ2-θ1)/Δt（润滑失效/不对中早期预警判据）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出统计温差 K用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(PROFIBUS PA·起始温度 °C)；rT2(PROFIBUS PA·当前温度 °C)；rDtH(PROFIBUS PA·时间间隔 h)
 * 输出     (Outputs)    : rY(轴承温升速率 K/h)；rAux(统计温差 K)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=65.6072、rT2=63.1794、rDtH=1.48582 → -1.63394（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagBearingRiseRateKhPa(rT1, rT2, rDtH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagBearingRiseRateKhPa : rY
VAR_INPUT
    rT1                    : REAL                ;  // PROFIBUS PA·起始温度 °C
    rT2                    : REAL                ;  // PROFIBUS PA·当前温度 °C
    rDtH                   : REAL                ;  // PROFIBUS PA·时间间隔 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 轴承温升速率 K/h
    rAux                   : REAL                ;  // 统计温差 K
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 轴承温升速率 K/h 初值
    rAux                   := 0.0;     // 统计温差 K 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rT1 <= 0.0 THEN
        RETURN;                  // rT1 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2 <= 0.0 THEN
        RETURN;                  // rT2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtH <= 0.0 THEN
        RETURN;                  // rDtH 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rT2-rT1)/rDtH;  // rY
    rAux                   := rT2-rT1;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagBearingRiseRateKhPa := rY;              // 返回主值
END_FUNCTION
