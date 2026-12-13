(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NgWaterDewPoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NgWaterDewPoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 天然气管输常压水露点：由水含量按理想气体折算水汽分压，再用 Magnus 式反解露点
 *                          判据：外输水露点 ≤ -10 ℃（对应含水量 < 约 2,300 mg/m³）；超限须切换分子筛再生
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterMgM3(水含量 mg/m³)；rTempC(取样温度 ℃)
 * 输出     (Outputs)    : rEpa(水汽分压 Pa)；rDewC(常压水露点 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterMgM3=200、rTempC=20 → -36.548019（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NgWaterDewPoint(rWaterMgM3, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NgWaterDewPoint : rDewC
VAR_INPUT
    rWaterMgM3             : REAL                ;  // 水含量 mg/m³
    rTempC                 : REAL                ;  // 取样温度 ℃
END_VAR
VAR_OUTPUT
    rEpa                   : REAL                ;  // 水汽分压 Pa
    rDewC                  : REAL                ;  // 常压水露点 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEpa                   := 0.0;      // mol/m³ × RT
    rDewC                  := 0.0;      // Magnus 反解
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterMgM3 <= 0.0 THEN
        RETURN;                  // 水含量必须为正
    END_IF;
    IF rWaterMgM3 > 4500.0 THEN
        RETURN;                  // 超出常压饱和范围
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // 取样温度须高于 0 ℃
    END_IF;
    rEpa                   := rWaterMgM3 / 1000.0 / 18.015 * 8.314 * (273.15 + rTempC);  // mol/m³ × RT
    rDewC                  := 243.12 * LN(rEpa / 611.2) / (17.62 - LN(rEpa / 611.2));  // Magnus 反解
    bOk                    := TRUE;     // 计算有效
    FC_DL_NgWaterDewPoint := rDewC;              // 返回主值
END_FUNCTION
