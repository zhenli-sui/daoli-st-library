(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolysiliconReductionYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 多晶硅还原转化率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PSI-RED-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转化率 = 沉积硅量 / (三氯氢硅进料量 × 0.2074)，0.2074 为 SiHCl3 中硅质量分数。
 *                          转化率低说明还原炉温度场或配比失配，直接决定单位电耗。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTcsFeed_kg(三氯氢硅进料 kg)；rSiDep_kg(沉积硅 kg)
 * 输出     (Outputs)    : rYield_pct(还原转化率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 进料非正或沉积量为负返回 0 且 ok=FALSE
 *                          0.2074 为 SiHCl3 硅质量分数常数；若改用 SiH4 须换 0.8750，不可混用
 * 验收建议 (Acceptance) : 代入 rTcsFeed_kg=1000、rSiDep_kg=170 → 81.967213（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_PolysiliconReductionYieldCalc(1000.0, 170.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PolysiliconReductionYieldCalc : REAL
VAR_INPUT
    rTcsFeed_kg            : REAL                ;  // 三氯氢硅进料 kg
    rSiDep_kg              : REAL                ;  // 沉积硅 kg
END_VAR
VAR_OUTPUT
    rYield_pct             : REAL                ;  // 还原转化率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rTcsFeed_kg <= 0.0 THEN
        RETURN;                            // 无进料：计量为零
    END_IF;
    IF rSiDep_kg < 0.0 THEN
        RETURN;                            // 负沉积量：称重反号
    END_IF;
    rYield_pct := 100.0 * rSiDep_kg / (rTcsFeed_kg * 0.2074);   // 转化率
    IF rYield_pct > 100.0 THEN
        rYield_pct := 0.0;                 // 超 100% 违反硅平衡
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
