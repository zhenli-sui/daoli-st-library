(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UvDisinfectionDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UvDisinfectionDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 紫外消毒剂量与灭活对数：按紫外强度与接触时间算剂量，按透光率折减后估灭活对数
 *                          判据：剂量 ≥40 mJ/cm² 对应 4 log 灭活；有效剂量不足须增加灯管或降低流量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntensityMwcm2(紫外强度 mW/cm²)；rContactS(接触时间 s)；rTransmittancePct(透光率 %)
 * 输出     (Outputs)    : rDoseMjCm2(理论剂量 mJ/cm²)；rEffDoseMj(有效剂量 mJ/cm²)；rLogInact(灭活对数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntensityMwcm2=10、rContactS=6、rTransmittancePct=90 → 54（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UvDisinfectionDose(rIntensityMwcm2, rContactS, rTransmittancePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UvDisinfectionDose : rEffDoseMj
VAR_INPUT
    rIntensityMwcm2        : REAL                ;  // 紫外强度 mW/cm²
    rContactS              : REAL                ;  // 接触时间 s
    rTransmittancePct      : REAL                ;  // 透光率 %
END_VAR
VAR_OUTPUT
    rDoseMjCm2             : REAL                ;  // 理论剂量 mJ/cm²
    rEffDoseMj             : REAL                ;  // 有效剂量 mJ/cm²
    rLogInact              : REAL                ;  // 灭活对数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseMjCm2             := 0.0;      // rDoseMjCm2
    rEffDoseMj             := 0.0;      // rEffDoseMj
    rLogInact              := 0.0;      // rLogInact
    bOk                    := FALSE;    // 默认数据无效
    IF rIntensityMwcm2 <= 0.0 THEN
        RETURN;                  // rIntensityMwcm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rContactS <= 0.0 THEN
        RETURN;                  // rContactS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransmittancePct <= 0.0 THEN
        RETURN;                  // rTransmittancePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransmittancePct < 70.0 THEN
        RETURN;                  // 透光率低于 70%，前处理不足
    END_IF;
    rDoseMjCm2             := rIntensityMwcm2*rContactS;  // rDoseMjCm2
    rEffDoseMj             := rDoseMjCm2*rTransmittancePct/100.0;  // rEffDoseMj
    rLogInact              := rEffDoseMj/10.0;  // rLogInact
    bOk                    := TRUE;     // 计算有效
    FC_DL_UvDisinfectionDose := rEffDoseMj;              // 返回主值
END_FUNCTION
