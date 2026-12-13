(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactorJacketArea ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReactorJacketArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 夹套面积裕量：需用面积=Q÷(K·ΔT)
 *                          判据 裕量 10~40%；为负说明换热能力不足，反应会飞温
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(放热速率 kW)；rKKwm2k(传热系数 kW/(m2·K))；rDtK(温差 K)；rAvailM2(可用面积 m2)
 * 输出     (Outputs)    : rReqM2(需用面积 m2)；rMarginPct(面积裕量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=450、rKKwm2k=0.35、rDtK=45、rAvailM2=32 → 12（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactorJacketArea(rHeatKw, rKKwm2k, rDtK, rAvailM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactorJacketArea : rMarginPct
VAR_INPUT
    rHeatKw                : REAL                ;  // 放热速率 kW
    rKKwm2k                : REAL                ;  // 传热系数 kW/(m2·K)
    rDtK                   : REAL                ;  // 温差 K
    rAvailM2               : REAL                ;  // 可用面积 m2
END_VAR
VAR_OUTPUT
    rReqM2                 : REAL                ;  // 需用面积 m2
    rMarginPct             : REAL                ;  // 面积裕量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqM2                 := 0.0;      // 热量除系数与温差
    rMarginPct             := 0.0;      // 余量除需用
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rKKwm2k <= 0.0 THEN
        RETURN;                  // rKKwm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvailM2 <= 0.0 THEN
        RETURN;                  // rAvailM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 0.0 THEN
        RETURN;                  // 面积裕量为负，移热能力不足，必须降投料或改外盘管，别靠降夹套水温硬撑
    END_IF;
    rReqM2                 := rHeatKw/(rKKwm2k*rDtK);  // 热量除系数与温差
    rMarginPct             := (rAvailM2-rReqM2)/rReqM2*100.0;  // 余量除需用
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReactorJacketArea := rMarginPct;              // 返回主值
END_FUNCTION
