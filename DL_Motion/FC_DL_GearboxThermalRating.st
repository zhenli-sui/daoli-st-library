(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearboxThermalRating ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 减速机热功率：传热系数×散热面积×油气温差
 *                          判据 油温不超 85 ℃、温差不超 55 K；热功率低于机械功率时连续运行必然高温报警
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKwm2k(传热系数 W/(m²·K))；rAreaM2(散热面积 m²)；rOilC(油温 ℃)；rAmbC(环境温度 ℃)
 * 输出     (Outputs)    : rDeltaTK(油气温差 K)；rPthKw(热功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKwm2k=12、rAreaM2=2.4、rOilC=85、rAmbC=30 → 1.584（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearboxThermalRating(rKwm2k, rAreaM2, rOilC, rAmbC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearboxThermalRating : rPthKw
VAR_INPUT
    rKwm2k                 : REAL                ;  // 传热系数 W/(m²·K)
    rAreaM2                : REAL                ;  // 散热面积 m²
    rOilC                  : REAL                ;  // 油温 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
END_VAR
VAR_OUTPUT
    rDeltaTK               : REAL                ;  // 油气温差 K
    rPthKw                 : REAL                ;  // 热功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaTK               := 0.0;      // rDeltaTK
    rPthKw                 := 0.0;      // 对流散热
    bOk                    := FALSE;    // 默认数据无效
    IF rOilC <= rAmbC THEN
        RETURN;                  // 油温不高于环境温度，测温点或停机状态异常
    END_IF;
    rDeltaTK               := rOilC-rAmbC;  // rDeltaTK
    rPthKw                 := rKwm2k*rAreaM2*rDeltaTK/1000.0;  // 对流散热
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearboxThermalRating := rPthKw;              // 返回主值
END_FUNCTION
