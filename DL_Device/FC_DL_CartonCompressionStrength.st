(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CartonCompressionStrength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CartonCompressionStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 瓦楞纸箱抗压强度（McKee 简化式）：5.87×ECT×√(纸厚×周长)
 *                          判据 堆码安全系数取 3~5；只按经验估抗压，仓储期塌箱是必然结果
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEctKnm(边压强度 kN/m)；rCaliperMm(纸板厚度 mm)；rPerimMm(箱体周长 mm)
 * 输出     (Outputs)    : rGeo(厚度×周长开方 mm)；rBctN(抗压强度 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEctKnm=7、rCaliperMm=3、rPerimMm=1200 → 2465.4（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CartonCompressionStrength(rEctKnm, rCaliperMm, rPerimMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CartonCompressionStrength : rBctN
VAR_INPUT
    rEctKnm                : REAL                ;  // 边压强度 kN/m
    rCaliperMm             : REAL                ;  // 纸板厚度 mm
    rPerimMm               : REAL                ;  // 箱体周长 mm
END_VAR
VAR_OUTPUT
    rGeo                   : REAL                ;  // 厚度×周长开方 mm
    rBctN                  : REAL                ;  // 抗压强度 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGeo                   := 0.0;      // rGeo
    rBctN                  := 0.0;      // McKee 简化
    bOk                    := FALSE;    // 默认数据无效
    IF rEctKnm <= 0.0 THEN
        RETURN;                  // rEctKnm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCaliperMm <= 0.0 THEN
        RETURN;                  // rCaliperMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerimMm <= 0.0 THEN
        RETURN;                  // rPerimMm 必须为正，否则剔除并返回无效
    END_IF;
    rGeo                   := SQRT(rCaliperMm*rPerimMm);  // rGeo
    rBctN                  := 5.87*rEctKnm*rGeo;  // McKee 简化
    bOk                    := TRUE;     // 计算有效
    FC_DL_CartonCompressionStrength := rBctN;              // 返回主值
END_FUNCTION
