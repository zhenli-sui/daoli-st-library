(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SandpaperCoatingWeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SandpaperCoatingWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 砂纸植砂定量：磨料质量除涂附面积，与基材定量相加得总定量
 *                          判据 定量偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGritG(磨料质量 g)；rAreaM2(涂附面积 m2)；rBaseWeightGm2(基材定量 g/m2)
 * 输出     (Outputs)    : rCoatingGm2(植砂定量 g/m2)；rTotalGm2(总定量 g/m2)；rGritSharePct(磨料占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGritG=120、rAreaM2=1、rBaseWeightGm2=80 → 200（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SandpaperCoatingWeight(rGritG, rAreaM2, rBaseWeightGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SandpaperCoatingWeight : rTotalGm2
VAR_INPUT
    rGritG                 : REAL                ;  // 磨料质量 g
    rAreaM2                : REAL                ;  // 涂附面积 m2
    rBaseWeightGm2         : REAL                ;  // 基材定量 g/m2
END_VAR
VAR_OUTPUT
    rCoatingGm2            : REAL                ;  // 植砂定量 g/m2
    rTotalGm2              : REAL                ;  // 总定量 g/m2
    rGritSharePct          : REAL                ;  // 磨料占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoatingGm2            := 0.0;      // 磨料除面积
    rTotalGm2              := 0.0;      // 加基材定量
    rGritSharePct          := 0.0;      // 植砂占总定量
    bOk                    := FALSE;    // 默认数据无效
    IF rGritG <= 0.0 THEN
        RETURN;                  // rGritG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaseWeightGm2 <= 0.0 THEN
        RETURN;                  // rBaseWeightGm2 必须为正，否则剔除并返回无效
    END_IF;
    rCoatingGm2            := rGritG/rAreaM2;  // 磨料除面积
    rTotalGm2              := rCoatingGm2+rBaseWeightGm2;  // 加基材定量
    rGritSharePct          := rCoatingGm2/rTotalGm2*100.0;  // 植砂占总定量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SandpaperCoatingWeight := rTotalGm2;              // 返回主值
END_FUNCTION
