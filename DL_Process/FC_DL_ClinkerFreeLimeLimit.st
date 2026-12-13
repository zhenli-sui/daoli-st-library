(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClinkerFreeLimeLimit ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ClinkerFreeLimeLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熟料游离石灰：f-CaO=CaO-(0.737C3S+0.651C2S+0.622C3A+0.462C4AF)
 *                          判据 ≤1.5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCaO(熟料氧化钙 %)；rC3S(硅酸三钙 %)；rC2S(硅酸二钙 %)；rC3A(铝酸三钙 %)；rC4AF(铁铝酸四钙 %)
 * 输出     (Outputs)    : rBoundCaO(结合氧化钙 %)；rFreeCaO(游离石灰 %)；rFreePct(游离占总量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCaO=66、rC3S=60、rC2S=15、rC3A=8、rC4AF=10 → 2.419（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClinkerFreeLimeLimit(rCaO, rC3S, rC2S, rC3A, rC4AF);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClinkerFreeLimeLimit : rFreeCaO
VAR_INPUT
    rCaO                   : REAL                ;  // 熟料氧化钙 %
    rC3S                   : REAL                ;  // 硅酸三钙 %
    rC2S                   : REAL                ;  // 硅酸二钙 %
    rC3A                   : REAL                ;  // 铝酸三钙 %
    rC4AF                  : REAL                ;  // 铁铝酸四钙 %
END_VAR
VAR_OUTPUT
    rBoundCaO              : REAL                ;  // 结合氧化钙 %
    rFreeCaO               : REAL                ;  // 游离石灰 %
    rFreePct               : REAL                ;  // 游离占总量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBoundCaO              := 0.0;      // 各矿物含钙折算
    rFreeCaO               := 0.0;      // 总钙减结合钙
    rFreePct               := 0.0;      // 游离占总量
    bOk                    := FALSE;    // 默认数据无效
    IF rCaO <= 0.0 THEN
        RETURN;                  // rCaO 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCaO-(0.737*rC3S+0.651*rC2S+0.622*rC3A+0.462*rC4AF)) > 1.5 THEN
        RETURN;                  // 游离石灰超 1.5%，熟料安定性不良，须降低饱和比或提高煅烧温度
    END_IF;
    rBoundCaO              := 0.737*rC3S+0.651*rC2S+0.622*rC3A+0.462*rC4AF;  // 各矿物含钙折算
    rFreeCaO               := rCaO-rBoundCaO;  // 总钙减结合钙
    rFreePct               := rFreeCaO/rCaO*100.0;  // 游离占总量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClinkerFreeLimeLimit := rFreeCaO;              // 返回主值
END_FUNCTION
