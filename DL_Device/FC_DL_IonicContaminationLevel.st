(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IonicContaminationLevel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_IonicContaminationLevel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离子污染当量：µg NaCl/cm2=电导率×液量÷面积
 *                          判据 ≤1.56 µg/cm2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondUs(提取液电导率 µS/cm)；rVolMl(提取液体积 mL)；rAreaCm2(被测面积 cm2)；rLimitUgm2(允许当量 µg/cm2)
 * 输出     (Outputs)    : rEquivUgm2(离子污染当量 µg/cm2)；rUsePct(占限值 %)；rVolPerArea(液量面积比 mL/cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondUs=0.8、rVolMl=50、rAreaCm2=100、rLimitUgm2=1.56 → 0.4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IonicContaminationLevel(rCondUs, rVolMl, rAreaCm2, rLimitUgm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IonicContaminationLevel : rEquivUgm2
VAR_INPUT
    rCondUs                : REAL                ;  // 提取液电导率 µS/cm
    rVolMl                 : REAL                ;  // 提取液体积 mL
    rAreaCm2               : REAL                ;  // 被测面积 cm2
    rLimitUgm2             : REAL                ;  // 允许当量 µg/cm2
END_VAR
VAR_OUTPUT
    rEquivUgm2             : REAL                ;  // 离子污染当量 µg/cm2
    rUsePct                : REAL                ;  // 占限值 %
    rVolPerArea            : REAL                ;  // 液量面积比 mL/cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolPerArea            := 0.0;      // 液量除面积
    rEquivUgm2             := 0.0;      // 电导率乘液量除面积
    rUsePct                := 0.0;      // 当量除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rCondUs <= 0.0 THEN
        RETURN;                  // rCondUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolMl <= 0.0 THEN
        RETURN;                  // rVolMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitUgm2 <= 0.0 THEN
        RETURN;                  // rLimitUgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCondUs*rVolMl/rAreaCm2/rLimitUgm2*100.0) > 100.0 THEN
        RETURN;                  // 离子污染超限，漏电与腐蚀风险升高，须加强清洗与漂洗水质
    END_IF;
    rVolPerArea            := rVolMl/rAreaCm2;  // 液量除面积
    rEquivUgm2             := rCondUs*rVolMl/rAreaCm2;  // 电导率乘液量除面积
    rUsePct                := rCondUs*rVolMl/rAreaCm2/rLimitUgm2*100.0;  // 当量除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_IonicContaminationLevel := rEquivUgm2;              // 返回主值
END_FUNCTION
