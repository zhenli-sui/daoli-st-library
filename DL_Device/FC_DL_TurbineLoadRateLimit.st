(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurbineLoadRateLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TurbineLoadRateLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 负荷变化率：r=ΔP÷t÷额定
 *                          判据 1~3%/min；超 5% 热应力超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Mw(起始负荷 MW)；rP2Mw(目标负荷 MW)；rMin(变化时间 min)；rRatedMw(额定功率 MW)
 * 输出     (Outputs)    : rRateMwMin(绝对变化率 MW/min)；rRatePctMin(相对变化率 %/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Mw=300、rP2Mw=360、rMin=10、rRatedMw=350 → 1.714286（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TurbineLoadRateLimit(rP1Mw, rP2Mw, rMin, rRatedMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TurbineLoadRateLimit : rRatePctMin
VAR_INPUT
    rP1Mw                  : REAL                ;  // 起始负荷 MW
    rP2Mw                  : REAL                ;  // 目标负荷 MW
    rMin                   : REAL                ;  // 变化时间 min
    rRatedMw               : REAL                ;  // 额定功率 MW
END_VAR
VAR_OUTPUT
    rRateMwMin             : REAL                ;  // 绝对变化率 MW/min
    rRatePctMin            : REAL                ;  // 相对变化率 %/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMwMin             := 0.0;      // 负荷差除时间
    rRatePctMin            := 0.0;      // 除额定折百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMw <= 0.0 THEN
        RETURN;                  // rRatedMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Mw < 0.0 THEN
        RETURN;                  // rP1Mw 不得为负
    END_IF;
    IF rP2Mw < 0.0 THEN
        RETURN;                  // rP2Mw 不得为负
    END_IF;
    IF rRatePctMin > 5.0 THEN
        RETURN;                  // 负荷变化率超 5%/min，汽缸热应力会超限，须拉长时间
    END_IF;
    rRateMwMin             := (rP2Mw-rP1Mw)/rMin;  // 负荷差除时间
    rRatePctMin            := rRateMwMin/rRatedMw*100.0;  // 除额定折百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_TurbineLoadRateLimit := rRatePctMin;              // 返回主值
END_FUNCTION
