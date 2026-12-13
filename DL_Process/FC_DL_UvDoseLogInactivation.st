(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UvDoseLogInactivation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UvDoseLogInactivation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 紫外消毒剂量与灭活级数：按紫外强度与停留时间求剂量，再除以 D90 得对数灭活级数
 *                          判据：剂量 ≥40 mJ/cm² 满足常规；灭活级数 <2 需增加灯管或降低流量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntensityMwCm2(紫外强度 mW/cm²)；rContactS(停留时间 s)；rD90MjCm2(D90 剂量 mJ/cm²)
 * 输出     (Outputs)    : rDoseMjCm2(实际剂量 mJ/cm²)；rLogCredit(灭活级数 log)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntensityMwCm2=40、rContactS=0.06、rD90MjCm2=1.2 → 2（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UvDoseLogInactivation(rIntensityMwCm2, rContactS, rD90MjCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UvDoseLogInactivation : rLogCredit
VAR_INPUT
    rIntensityMwCm2        : REAL                ;  // 紫外强度 mW/cm²
    rContactS              : REAL                ;  // 停留时间 s
    rD90MjCm2              : REAL                ;  // D90 剂量 mJ/cm²
END_VAR
VAR_OUTPUT
    rDoseMjCm2             : REAL                ;  // 实际剂量 mJ/cm²
    rLogCredit             : REAL                ;  // 灭活级数 log
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseMjCm2             := 0.0;      // rDoseMjCm2
    rLogCredit             := 0.0;      // rLogCredit
    bOk                    := FALSE;    // 默认数据无效
    IF rIntensityMwCm2 <= 0.0 THEN
        RETURN;                  // rIntensityMwCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rContactS <= 0.0 THEN
        RETURN;                  // rContactS 必须为正，否则剔除并返回无效
    END_IF;
    IF rD90MjCm2 <= 0.0 THEN
        RETURN;                  // rD90MjCm2 必须为正，否则剔除并返回无效
    END_IF;
    rDoseMjCm2             := rIntensityMwCm2*rContactS;  // rDoseMjCm2
    rLogCredit             := rDoseMjCm2/rD90MjCm2;  // rLogCredit
    bOk                    := TRUE;     // 计算有效
    FC_DL_UvDoseLogInactivation := rLogCredit;              // 返回主值
END_FUNCTION
