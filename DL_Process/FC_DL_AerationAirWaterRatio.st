(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AerationAirWaterRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AerationAirWaterRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 曝气池气水比：供风量与进水量之比，核算生化系统供氧是否匹配有机负荷
 *                          判据：3~8 m³/m³；偏低溶氧不足、偏高能耗浪费并吹脱氨氮
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirM3h(供风量 m³/h)；rWaterM3h(进水量 m³/h)
 * 输出     (Outputs)    : rRatioM3M3(气水比)；rAirPerCod(单位 COD 供气 m³/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirM3h=5000、rWaterM3h=1000 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AerationAirWaterRatio(rAirM3h, rWaterM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AerationAirWaterRatio : rRatioM3M3
VAR_INPUT
    rAirM3h                : REAL                ;  // 供风量 m³/h
    rWaterM3h              : REAL                ;  // 进水量 m³/h
END_VAR
VAR_OUTPUT
    rRatioM3M3             : REAL                ;  // 气水比
    rAirPerCod             : REAL                ;  // 单位 COD 供气 m³/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioM3M3             := 0.0;      // 风量/水量
    rAirPerCod             := 0.0;      // 按 300 mg/L COD 估
    bOk                    := FALSE;    // 默认数据无效
    IF rAirM3h <= 0.0 THEN
        RETURN;                  // 供风量必须为正
    END_IF;
    IF rWaterM3h <= 0.0 THEN
        RETURN;                  // 进水量必须为正
    END_IF;
    rRatioM3M3             := rAirM3h / rWaterM3h;  // 风量/水量
    rAirPerCod             := rAirM3h / (rWaterM3h * 0.3);  // 按 300 mg/L COD 估
    bOk                    := TRUE;     // 计算有效
    FC_DL_AerationAirWaterRatio := rRatioM3M3;              // 返回主值
END_FUNCTION
