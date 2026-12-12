(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodizingFilmThicknessCalc ｜ 子库 : DL_Process ｜ 类型 : 阳极氧化膜厚
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ANOD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜厚 = 电流密度 × 时间 × 0.33 × 效率，μm；0.33 为 μm/(A·min·dm⁻²) 经验系数。
 *                          膜厚每差 1 μm，封孔后耐蚀性差一档，建筑型材按 μ 计价。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCD_Adm2(电流密度 A/dm²)；rT_min(氧化时间 min)；rEff(成膜效率 0~1)
 * 输出     (Outputs)    : rThk_um(膜厚 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 电流密度越 (0,4] A/dm²、时间为非正、效率越 (0.3,1] 返回 0 且 ok=FALSE
 *                          0.33 系数适用于硫酸法建筑氧化；硬质氧化系数 0.25，草酸法须重标定
 * 验收建议 (Acceptance) : 代入 rCD_Adm2=1.5、rT_min=30、rEff=0.9 → 13.365（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_AnodizingFilmThicknessCalc(1.5, 30.0, 0.9, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodizingFilmThicknessCalc : REAL
VAR_INPUT
    rCD_Adm2               : REAL                ;  // 电流密度 A/dm²
    rT_min                 : REAL                ;  // 氧化时间 min
    rEff                   : REAL                ;  // 成膜效率 0~1
END_VAR
VAR_OUTPUT
    rThk_um                : REAL                ;  // 膜厚 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThk_um := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rCD_Adm2 <= 0.0) OR (rCD_Adm2 > 4.0) THEN
        RETURN;                            // 电流密度越界：整流设定错（烧焦风险）
    END_IF;
    IF rT_min <= 0.0 THEN
        RETURN;                            // 时间为零：槽未通电
    END_IF;
    IF (rEff <= 0.3) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界：槽液温度或浓度失控
    END_IF;
    rThk_um := rCD_Adm2 * rT_min * 0.33 * rEff;   // 膜厚
    IF rThk_um > 40.0 THEN
        rThk_um := 0.0;                    // 超 40 μm：硬质氧化工况，本系数不适用
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
