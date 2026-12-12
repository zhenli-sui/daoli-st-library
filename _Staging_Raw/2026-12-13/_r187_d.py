# -*- coding: utf-8 -*-
"""R187 D 段：AUTHOR 主创 6 件（功能安全 / 继电保护 / 状态诊断），origin=original-author。
六族均为本轮内联新族（registry 全表对应语义词 0 命中：1oo2、励磁涌流二次谐波、
套管介质损耗、保护级差、零点漂移、冲蚀临界流速）。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

FM.FAMS.update({
    "y01": dict(
        ins=[('rLambdaDu', 'REAL', '单通道未检出危险失效率 /h'), ('rTi', 'REAL', '检验测试间隔 h'),
             ('rBeta', 'REAL', '共因失效因子 0~1')],
        outs=[('rPfd', 'REAL', '1oo2 平均失效概率 PFDavg'), ('bOk', 'BOOL', '数据有效且 PFD<=0.1')],
        locs=[('rL2T2', 'REAL', 'λ²·TI² 中间量')],
        body="""
    rPfd := 0.0;                                          // PFD 清零
    bOk := FALSE;                                         // 默认无效
    IF (rLambdaDu <= 0.0) OR (rTi <= 0.0) THEN            // 失效率/间隔非正
        RETURN;                                           // 参数非法
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 1.0) THEN                // 共因因子越界
        RETURN;                                           // 不得负值或超 1
    END_IF;
    rL2T2 := rLambdaDu * rLambdaDu * rTi * rTi;           // λ²·TI²
    rPfd := 2.0 * (1.0 - rBeta) * rL2T2 / 3.0;            // 独立通道项 2λ²TI²/3
    rPfd := rPfd + rBeta * rLambdaDu * rTi * 0.5;         // 共因项 β·λ·TI/2
    IF rPfd > 0.1 THEN                                    // 超 SIL1 上限
        {F} := rPfd;                                      // 回真实值
        RETURN;                                           // 不满足 SIL1
    END_IF;
    bOk := TRUE;                                          // 满足 SIL1 及以上
    {F} := rPfd;                                          // 返回主值
""",
        py="0.0 if (rLambdaDu<=0.0 or rTi<=0.0 or rBeta<0.0 or rBeta>1.0) else (2.0*(1.0-rBeta)*rLambdaDu*rLambdaDu*rTi*rTi/3.0 + rBeta*rLambdaDu*rTi*0.5)",
        ret="REAL"),

    "y02": dict(
        ins=[('rI1', 'REAL', '差流基波有效值 A'), ('rI2', 'REAL', '差流二次谐波有效值 A'),
             ('rKset', 'REAL', '二次谐波闭锁整定值 0~1')],
        outs=[('rRatio', 'REAL', '二次谐波比 I2/I1'), ('bBlock', 'BOOL', '涌流闭锁动作'), ('bOk', 'BOOL', '数据有效')],
        locs=[],
        body="""
    rRatio := 0.0;                                        // 比值清零
    bBlock := FALSE;                                      // 默认不闭锁
    bOk := FALSE;                                         // 默认无效
    IF (rI1 <= 0.0) OR (rI2 < 0.0) THEN                   // 基波非正/谐波为负
        RETURN;                                           // 采样无效
    END_IF;
    IF (rKset <= 0.0) OR (rKset >= 1.0) THEN              // 整定值越 (0,1)
        RETURN;                                           // 定值非法
    END_IF;
    rRatio := rI2 / rI1;                                  // 二次谐波占比
    IF rRatio > rKset THEN                                // 超闭锁门槛
        bBlock := TRUE;                                   // 判励磁涌流，闭锁差动
    END_IF;
    bOk := TRUE;                                          // 有效
    {F} := rRatio;                                        // 返回主值
""",
        py="0.0 if (rI1<=0.0 or rI2<0.0 or rKset<=0.0 or rKset>=1.0) else rI2/rI1",
        ret="REAL"),

    "y03": dict(
        ins=[('rPw', 'REAL', '介质损耗功率 W'), ('rCp', 'REAL', '电容量 pF'),
             ('rUkv', 'REAL', '运行电压 kV'), ('rF', 'REAL', '试验频率 Hz')],
        outs=[('rTand', 'REAL', '介质损耗因数 tanδ %'), ('bOk', 'BOOL', '数据有效')],
        locs=[('rC', 'REAL', '电容量 F'), ('rU', 'REAL', '电压 V'), ('rQ', 'REAL', '无功容量 var')],
        body="""
    rTand := 0.0;                                         // tanδ 清零
    bOk := FALSE;                                         // 默认无效
    IF (rPw <= 0.0) OR (rCp <= 0.0) THEN                  // 损耗/电容非正
        RETURN;                                           // 参数非法
    END_IF;
    IF (rUkv <= 0.0) OR (rF <= 0.0) THEN                  // 电压/频率非正
        RETURN;                                           // 参数非法
    END_IF;
    rC := rCp * 1.0E-12;                                  // pF→F
    rU := rUkv * 1000.0;                                  // kV→V
    rQ := 6.2831853 * rF * rC * rU * rU;                  // Q=ωCU²
    rTand := rPw / rQ * 100.0;                            // tanδ%=P/Q×100
    bOk := TRUE;                                          // 有效
    {F} := rTand;                                         // 返回主值
""",
        py="0.0 if (rPw<=0.0 or rCp<=0.0 or rUkv<=0.0 or rF<=0.0) else rPw/(6.2831853*rF*(rCp*1.0E-12)*(rUkv*1000.0)**2)*100.0",
        ret="REAL"),

    "y04": dict(
        ins=[('rTup', 'REAL', '上级保护动作时间 s'), ('rTdown', 'REAL', '下级保护动作时间 s'),
             ('rGapMin', 'REAL', '最小级差要求 s')],
        outs=[('rGap', 'REAL', '实际级差 s'), ('bOk', 'BOOL', '配合正确')],
        locs=[],
        body="""
    rGap := 0.0;                                          // 级差清零
    bOk := FALSE;                                         // 默认不满足
    IF (rTup <= 0.0) OR (rTdown <= 0.0) THEN              // 动作时间非正
        RETURN;                                           // 参数非法
    END_IF;
    IF rGapMin < 0.0 THEN                                 // 级差要求为负
        RETURN;                                           // 定值非法
    END_IF;
    rGap := rTup - rTdown;                                // Δt=t上级-t下级（正值=配合正确）
    IF rGap >= rGapMin THEN                               // 达到最小级差
        bOk := TRUE;                                      // 选择性满足
    END_IF;
    {F} := rGap;                                          // 返回主值（负值即越级失配）
""",
        py="0.0 if (rTup<=0.0 or rTdown<=0.0 or rGapMin<0.0) else rTup-rTdown",
        ret="REAL"),

    "y05": dict(
        ins=[('rZ1', 'REAL', '首次校准零点 mV'), ('rZ2', 'REAL', '复校零点 mV'),
             ('rSpan', 'REAL', '量程 mV'), ('rYears', 'REAL', '间隔年数')],
        outs=[('rDrift', 'REAL', '零点漂移 %FS/年'), ('bExceed', 'BOOL', '超 0.5 %FS/年'),
              ('bOk', 'BOOL', '数据有效')],
        locs=[],
        body="""
    rDrift := 0.0;                                        // 漂移率清零
    bExceed := FALSE;                                     // 默认未超限
    bOk := FALSE;                                         // 默认无效
    IF (rSpan <= 0.0) OR (rYears <= 0.0) THEN             // 量程/年数非正
        RETURN;                                           // 参数非法
    END_IF;
    rDrift := ABS(rZ2 - rZ1) / rSpan * 100.0;             // 零点变化占量程 %
    rDrift := rDrift / rYears;                            // 折年漂移率
    IF rDrift > 0.5 THEN                                  // 超 0.5 %FS/年
        bExceed := TRUE;                                  // 判失准，需重标定
    END_IF;
    bOk := TRUE;                                          // 有效
    {F} := rDrift;                                        // 返回主值
""",
        py="0.0 if (rSpan<=0.0 or rYears<=0.0) else abs(rZ2-rZ1)/rSpan*100.0/rYears",
        ret="REAL"),

    "y06": dict(
        ins=[('rRho', 'REAL', '介质工况密度 kg/m3'), ('rVel', 'REAL', '实际流速 m/s'),
             ('rC', 'REAL', 'API RP 14E 常数（连续工况 100）')],
        outs=[('rVc', 'REAL', '临界冲蚀流速 m/s'), ('bOk', 'BOOL', '流速未超临界')],
        locs=[],
        body="""
    rVc := 0.0;                                           // 临界流速清零
    bOk := FALSE;                                         // 默认超限
    IF (rRho <= 0.0) OR (rVel <= 0.0) THEN                // 密度/流速非正
        RETURN;                                           // 参数非法
    END_IF;
    IF rC <= 0.0 THEN                                     // 常数非正
        RETURN;                                           // 参数非法
    END_IF;
    rVc := 1.22 * rC / SQRT(rRho);                         // Ve=1.22·C/√ρ
    IF rVel <= rVc THEN                                   // 未超临界
        bOk := TRUE;                                      // 冲蚀可控
    END_IF;
    {F} := rVc;                                           // 返回主值
""",
        py="0.0 if (rRho<=0.0 or rVel<=0.0 or rC<=0.0) else 1.22*rC/math.sqrt(rRho)",
        ret="REAL"),
})

ITEMS = [
    ('y01', 'FC_DL_SifOneooTwoPfdCalc', 'DL_Diag', 'FC',
     '安全仪表功能 1oo2 冗余结构，单通道未检出危险失效率 2.5e-6 /h，检验测试间隔 8760 h，共因失效因子 0.05，求 PFDavg 并判是否满足 SIL1（≤0.1）。',
     ['安全仪表', '1oo2结构', '共因失效'], {'rLambdaDu': 0.0000025, 'rTi': 8760.0, 'rBeta': 0.05}),

    ('y02', 'FC_DL_TransformerInrushHarmonicBlockCalc', 'DL_Diag', 'FC',
     '变压器差动保护励磁涌流判别，差流基波 1200 A，二次谐波 260 A，闭锁整定值 0.15，求二次谐波比并判是否闭锁差动。',
     ['励磁涌流', '二次谐波', '差动保护'], {'rI1': 1200.0, 'rI2': 260.0, 'rKset': 0.15}),

    ('y03', 'FC_DL_BushingTanDeltaCalc', 'DL_Diag', 'FC',
     '110 kV 电容型套管预防性试验，介质损耗 12 W，电容量 400 pF，试验电压 110 kV，频率 50 Hz，求介质损耗因数 tanδ（%）并判是否超 1.0 % 注意值。',
     ['套管', '介质损耗', '状态检修'], {'rPw': 12.0, 'rCp': 400.0, 'rUkv': 110.0, 'rF': 50.0}),

    ('y04', 'FC_DL_ProtectionGradingGapCalc', 'DL_Diag', 'FC',
     '配电上下级保护配合校验，下级过流动作时间 0.15 s，上级 0.55 s，最小级差要求 0.30 s，求实际级差并判选择性是否成立。',
     ['保护配合', '级差', '选择性'], {'rTup': 0.55, 'rTdown': 0.15, 'rGapMin': 0.3}),

    ('y05', 'FC_DL_TransmitterZeroDriftCalc', 'DL_Diag', 'FC',
     '压力变送器零点漂移复核，首次校准零点 1.2 mV，一年后复校零点 2.9 mV，量程 1000 mV，求折年零点漂移率（%FS/年）并判是否超 0.5 需重标定。',
     ['变送器', '零点漂移', '校准'], {'rZ1': 1.2, 'rZ2': 2.9, 'rSpan': 1000.0, 'rYears': 1.0}),

    ('y06', 'FC_DL_PipeErosionVelocityChk', 'DL_Diag', 'FC',
     '含砂原油管线冲蚀校核，工况密度 750 kg/m3，实际流速 3.2 m/s，API RP 14E 常数取 100，求临界冲蚀流速（m/s）并判是否超限。',
     ['管道', '冲蚀', '临界流速'], {'rRho': 750.0, 'rVel': 3.2, 'rC': 100.0}),
]
