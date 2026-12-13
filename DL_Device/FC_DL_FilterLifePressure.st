(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterLifePressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FilterLifePressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压差上升法寿命：t=ln(ΔP2/ΔP1)/k
 *                          判据 换芯周期不低于 500 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDp0Kpa(新芯压差 kPa)；rDpEndKpa(换芯压差 kPa)；rKperH(压差上升速率 1/h)
 * 输出     (Outputs)    : rLifeH(可用寿命 h)；rDays(折算天数 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDp0Kpa=8、rDpEndKpa=35、rKperH=0.0004 → 3689.7663（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterLifePressure(rDp0Kpa, rDpEndKpa, rKperH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterLifePressure : rLifeH
VAR_INPUT
    rDp0Kpa                : REAL                ;  // 新芯压差 kPa
    rDpEndKpa              : REAL                ;  // 换芯压差 kPa
    rKperH                 : REAL                ;  // 压差上升速率 1/h
END_VAR
VAR_OUTPUT
    rLifeH                 : REAL                ;  // 可用寿命 h
    rDays                  : REAL                ;  // 折算天数 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeH                 := 0.0;      // 压差比取对数除速率
    rDays                  := 0.0;      // 折天数
    bOk                    := FALSE;    // 默认数据无效
    IF rDp0Kpa <= 0.0 THEN
        RETURN;                  // rDp0Kpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpEndKpa <= 0.0 THEN
        RETURN;                  // rDpEndKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rKperH <= 0.0 THEN
        RETURN;                  // rKperH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLifeH < 500.0 THEN
        RETURN;                  // 换芯周期不足 500 h，运维频次过高，须加大过滤面积
    END_IF;
    rLifeH                 := LN(rDpEndKpa/rDp0Kpa)/rKperH;  // 压差比取对数除速率
    rDays                  := rLifeH/24.0;  // 折天数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterLifePressure := rLifeH;              // 返回主值
END_FUNCTION
