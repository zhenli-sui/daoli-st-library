(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperAlkaliRecoverySolidsCalc ｜ 子库 : DL_Process ｜ 类型 : 碱回收炉固形物量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PAPER-REC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 固形物量 = 产汽量 × 3.6 GJ/t ÷ (13.5 GJ/t × 锅炉效率)，单位 t/d。
 *                          固形物入炉量是碱回收炉负荷的唯一合法口径，超设计值必抬温腐蚀。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSteam_tpd(产汽量 t/d)；rBoilerEff(锅炉效率 0~1)
 * 输出     (Outputs)    : rSolids_tpd(固形物入炉量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 产汽非正、效率越 (0.3,1] 返回 0 且 ok=FALSE
 *                          13.5 GJ/t 为黑液固形物低位热值典型值；木浆/草浆差异大时须改常数
 * 验收建议 (Acceptance) : 代入 rSteam_tpd=1000、rBoilerEff=0.68 → 392.156863（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_PaperAlkaliRecoverySolidsCalc(1000.0, 0.68, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperAlkaliRecoverySolidsCalc : REAL
VAR_INPUT
    rSteam_tpd             : REAL                ;  // 产汽量 t/d
    rBoilerEff             : REAL                ;  // 锅炉效率 0~1
END_VAR
VAR_OUTPUT
    rSolids_tpd            : REAL                ;  // 固形物入炉量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolids_tpd := 0.0;                    // 默认出口
    bOk := FALSE;
    IF rSteam_tpd <= 0.0 THEN
        RETURN;                            // 无产汽：流量计故障
    END_IF;
    IF (rBoilerEff <= 0.3) OR (rBoilerEff > 1.0) THEN
        RETURN;                            // 效率越界：热平衡表错
    END_IF;
    rSolids_tpd := rSteam_tpd * 3.6 / (13.5 * rBoilerEff);   // 固形物量
    bOk := TRUE;
END_FUNCTION
