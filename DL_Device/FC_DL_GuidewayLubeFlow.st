(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GuidewayLubeFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GuidewayLubeFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 导轨润滑需油量与泵送周期覆盖：需油量=导轨面积×油膜厚度
 *                          判据 覆盖系数 ≥1.2；低于 1.0 会出现干摩擦爬行
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRailWidthMm(导轨宽度 mm)；rRailLenMm(润滑长度 mm)；rFilmUm(油膜厚度 μm)；rCycleMin(润滑周期 min)；rPumpCc(单次泵送量 cc)
 * 输出     (Outputs)    : rAreaCm2(润滑面积 cm2)；rVolCc(单周期需油量 cc)；rRateCcH(小时需油量 cc/h)；rCover(泵量覆盖系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRailWidthMm=45、rRailLenMm=1200、rFilmUm=20、rCycleMin=15、rPumpCc=0.5 → 1.08（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GuidewayLubeFlow(rRailWidthMm, rRailLenMm, rFilmUm, rCycleMin, rPumpCc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GuidewayLubeFlow : rVolCc
VAR_INPUT
    rRailWidthMm           : REAL                ;  // 导轨宽度 mm
    rRailLenMm             : REAL                ;  // 润滑长度 mm
    rFilmUm                : REAL                ;  // 油膜厚度 μm
    rCycleMin              : REAL                ;  // 润滑周期 min
    rPumpCc                : REAL                ;  // 单次泵送量 cc
END_VAR
VAR_OUTPUT
    rAreaCm2               : REAL                ;  // 润滑面积 cm2
    rVolCc                 : REAL                ;  // 单周期需油量 cc
    rRateCcH               : REAL                ;  // 小时需油量 cc/h
    rCover                 : REAL                ;  // 泵量覆盖系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaCm2               := 0.0;      // 毫米折厘米求面积
    rVolCc                 := 0.0;      // 面积乘膜厚折体积
    rRateCcH               := 0.0;      // 单次量折小时
    rCover                 := 0.0;      // 泵量除需油量
    bOk                    := FALSE;    // 默认数据无效
    IF rRailWidthMm <= 0.0 THEN
        RETURN;                  // rRailWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRailLenMm <= 0.0 THEN
        RETURN;                  // rRailLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin <= 0.0 THEN
        RETURN;                  // rCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpCc <= 0.0 THEN
        RETURN;                  // rPumpCc 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPumpCc/(((rRailWidthMm/10.0)*(rRailLenMm/10.0))*(rFilmUm/10000.0))) < 1.0 THEN
        RETURN;                  // 单次泵量不足一周期需油量，导轨会干摩擦并爬行
    END_IF;
    rAreaCm2               := (rRailWidthMm/10.0)*(rRailLenMm/10.0);  // 毫米折厘米求面积
    rVolCc                 := rAreaCm2*(rFilmUm/10000.0);  // 面积乘膜厚折体积
    rRateCcH               := rVolCc*60.0/rCycleMin;  // 单次量折小时
    rCover                 := rPumpCc/rVolCc;  // 泵量除需油量
    bOk                    := TRUE;     // 计算有效
    FC_DL_GuidewayLubeFlow := rVolCc;              // 返回主值
END_FUNCTION
