# -*- coding: utf-8 -*-
"""R188 D 段：AUTHOR 主创 6 件。族 z15~z20 本轮新写，走控制算法/顺序控制/数据结构/信号处理。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM


def F(ins, outs, *rest, ret="REAL"):
    """兼容两种调用序：F(ins,outs,body,py) 与 F(ins,outs,locs,body,py)。"""
    locs, body, py = (), "", ""
    if isinstance(rest[0], list):
        locs, body, py = rest[0], rest[1], rest[2]
    else:
        body, py = rest[0], rest[1]
    if len(rest) >= 4:
        ret = rest[3]
    return dict(ins=ins, outs=outs, locs=list(locs), body=body, py=py, ret=ret)


# z15 采样周期相位限制：φ=180·f·T ≤ φmax ⇒ Tmax=φmax/(180·f)
FM.FAMS["z15"] = F(
    [('rF', 'REAL', '闭环带宽 Hz'), ('rPhiMax', 'REAL', '允许相位滞后 deg'),
     ('rTsel', 'REAL', '已选采样周期 ms')],
    [('rTmax', 'REAL', '允许最大周期 ms'), ('rPhiSel', 'REAL', '所选周期相位滞后 deg'), ('bOk', 'BOOL', '所选周期合规')],
    """
    rTmax := 0.0;                                // 上限周期清零
    rPhiSel := 0.0;                              // 实际滞后清零
    bOk := FALSE;                                // 默认不合规
    IF (rF <= 0.0) OR (rPhiMax <= 0.0) THEN      // 带宽/允许滞后非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsel <= 0.0 THEN                         // 周期非正
        RETURN;                                  // 参数非法
    END_IF;
    rTmax := rPhiMax / (180.0 * rF) * 1000.0;    // Tmax=φmax/(180f)，单位 ms
    rPhiSel := 180.0 * rF * (rTsel / 1000.0);    // φ=180·f·T
    IF rPhiSel <= rPhiMax THEN                   // 滞后未超允许值
        bOk := TRUE;                             // 合规
    END_IF;
    {F} := rTmax;                                // 返回主值
""",
    "0.0 if (rF<=0.0 or rPhiMax<=0.0 or rTsel<=0.0) else rPhiMax/(180.0*rF)*1000.0")

# z16 阀权度与实际可调比：R_act=R_id·√S
FM.FAMS["z16"] = F(
    [('rRid', 'REAL', '理想可调比'), ('rS', 'REAL', '阀权度 0~1'),
     ('rQmax', 'REAL', '最大流量 m3/h')],
    [('rRact', 'REAL', '实际可调比'), ('rQmin', 'REAL', '可稳定控制最小流量 m3/h'), ('bOk', 'BOOL', '阀权度合格')],
    """
    rRact := 0.0;                                // 实际可调比清零
    rQmin := 0.0;                                // 最小流量清零
    bOk := FALSE;                                // 默认不合格
    IF (rRid <= 1.0) OR (rQmax <= 0.0) THEN      // 可调比/最大流量非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rS <= 0.0) OR (rS > 1.0) THEN            // 阀权度越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rRact := rRid * SQRT(rS);                    // R_act=R_id·√S
    rQmin := rQmax / rRact;                      // 可稳定控制最小流量
    IF rS >= 0.3 THEN                            // 阀权度≥0.3 判合格
        bOk := TRUE;                             // 合格
    END_IF;
    {F} := rRact;                                // 返回主值
""",
    "0.0 if (rRid<=1.0 or rQmax<=0.0 or rS<=0.0 or rS>1.0) else rRid*math.sqrt(rS)")

# z17 顺序步超时判据：t_allow=t_base·k+t_margin
FM.FAMS["z17"] = F(
    [('rElapsed', 'REAL', '本步已耗时 s'), ('rBase', 'REAL', '基准步时 s'),
     ('rFac', 'REAL', '工况系数 ≥1'), ('rMargin', 'REAL', '固定余量 s')],
    [('rAllow', 'REAL', '允许步时 s'), ('rRemain', 'REAL', '剩余时间 s'), ('bOver', 'BOOL', '超时')],
    """
    rAllow := 0.0;                               // 允许步时清零
    rRemain := 0.0;                              // 剩余时间清零
    bOver := FALSE;                              // 默认未超时
    IF (rBase <= 0.0) OR (rElapsed < 0.0) THEN   // 基准步时/已耗时非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rFac < 1.0) OR (rMargin < 0.0) THEN      // 系数/余量越界
        RETURN;                                  // 参数非法
    END_IF;
    rAllow := rBase * rFac + rMargin;            // 允许步时
    rRemain := rAllow - rElapsed;                // 剩余时间
    IF rElapsed > rAllow THEN                    // 超过允许步时
        bOver := TRUE;                           // 置超时
    END_IF;
    {F} := rAllow;                               // 返回主值
""",
    "0.0 if (rBase<=0.0 or rElapsed<0.0 or rFac<1.0 or rMargin<0.0) else rBase*rFac+rMargin")

# z18 搅拌放大叶轮转速：恒单位体积功率 N2=N1·(D1/D2)^(2/3)
FM.FAMS["z18"] = F(
    [('rN1', 'REAL', '模型桨转速 r/min'), ('rD1', 'REAL', '模型桨径 m'),
     ('rD2', 'REAL', '放大桨径 m')],
    [('rN2', 'REAL', '放大后转速 r/min'), ('rTip1', 'REAL', '模型叶端速度 m/s'), ('bOk', 'BOOL', '叶端速度未超限')],
    [('rRatio', 'REAL', '桨径比')],
    """
    rN2 := 0.0;                                  // 放大转速清零
    rTip1 := 0.0;                                // 叶端速度清零
    rRatio := 0.0;                               // 桨径比清零
    bOk := FALSE;                                // 默认超限
    IF (rN1 <= 0.0) OR (rD1 <= 0.0) OR (rD2 <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rD1 / rD2;                         // D1/D2
    rN2 := rN1 * EXPT(rRatio, 0.6666667);        // N2=N1·(D1/D2)^(2/3)
    rTip1 := 3.14159265 * rD1 * rN1 / 60.0;      // 模型叶端线速度
    IF rTip1 <= 5.5 THEN                         // 叶端速度≤5.5 m/s 不剪切失活
        bOk := TRUE;                             // 未超限
    END_IF;
    {F} := rN2;                                  // 返回主值
""",
    "0.0 if (rN1<=0.0 or rD1<=0.0 or rD2<=0.0) else rN1*(rD1/rD2)**(2.0/3.0)")

# z19 环形缓冲覆盖与有效长度（整数语义）
FM.FAMS["z19"] = F(
    [('rWrites', 'DINT', '累计写入条数'), ('rCap', 'DINT', '缓冲区容量')],
    [('rWraps', 'DINT', '已覆盖圈数'), ('rValid', 'DINT', '当前有效条数'), ('bWrapped', 'BOOL', '发生过覆盖')],
    [('rTmp', 'DINT', '写入数减一')],
    """
    rWraps := 0;                                 // 圈数清零
    rValid := 0;                                 // 有效数清零
    bWrapped := FALSE;                           // 默认未覆盖
    IF (rWrites <= 0) OR (rCap <= 0) THEN        // 计数/容量非正
        RETURN;                                  // 参数非法
    END_IF;
    rTmp := rWrites - 1;                         // 首条不占位，先减一
    rWraps := rTmp / rCap;                       // 整数除法得圈数
    rValid := rWrites;                           // 先取写入数
    IF rValid > rCap THEN                        // 超过容量即满
        rValid := rCap;                          // 封顶为容量
    END_IF;
    IF rWraps >= 1 THEN                          // 至少覆盖一圈
        bWrapped := TRUE;                        // 置覆盖标志
    END_IF;
    {F} := rWraps;                               // 返回圈数
""",
    "0 if (rWrites<=0 or rCap<=0) else (rWrites-1)//rCap",
    ret="DINT")

# z20 一阶低通响应：衰减=1/√(1+(ωτ)²)，滞后=atan(ωτ)
FM.FAMS["z20"] = F(
    [('rF', 'REAL', '信号频率 Hz'), ('rTau', 'REAL', '滤波时间常数 s')],
    [('rAtt', 'REAL', '幅值衰减比'), ('rPhi', 'REAL', '相位滞后 deg'), ('bOk', 'BOOL', '衰减在可用带内')],
    [('rWt', 'REAL', 'ω·τ')],
    """
    rAtt := 0.0;                                 // 衰减比清零
    rPhi := 0.0;                                 // 相位滞后清零
    rWt := 0.0;                                  // ωτ 清零
    bOk := FALSE;                                // 默认不可用
    IF (rF <= 0.0) OR (rTau <= 0.0) THEN         // 频率/时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    rWt := 6.2831853 * rF * rTau;                // ωτ
    rAtt := 1.0 / SQRT(1.0 + rWt * rWt);         // 衰减比
    rPhi := ATAN2(rWt, 1.0) * 57.29578;          // 相位滞后 deg
    IF rAtt >= 0.9 THEN                          // 衰减≥0.9 视为通带内
        bOk := TRUE;                             // 可用
    END_IF;
    {F} := rAtt;                                 // 返回主值
""",
    "0.0 if (rF<=0.0 or rTau<=0.0) else 1.0/math.sqrt(1.0+(6.2831853*rF*rTau)**2)")

ITEMS = [
    ('z15', 'FC_DL_SamplingPeriodPhaseLimitCalc', 'DL_Algo', 'FC',
     '伺服位置环控制器采样周期核算，闭环带宽 45 Hz，允许由采样保持引入的相位滞后 5 deg，现选周期 2 ms，求允许最大周期（ms）与所选周期实际滞后（deg）并判合规。',
     ['采样周期', '相位滞后', '离散化'], {'rF': 45.0, 'rPhiMax': 5.0, 'rTsel': 2.0}),

    ('z16', 'FC_DL_ValveAuthorityRangeRatioCalc', 'DL_Process', 'FC',
     '换热站二次侧调节阀选型复核，理想可调比 50，阀权度 0.35，最大流量 82 m3/h，求实际可调比与可稳定控制的最小流量（m3/h），并判阀权度是否达 0.3 合格线。',
     ['调节阀', '阀权度', '可调比'], {'rRid': 50.0, 'rS': 0.35, 'rQmax': 82.0}),

    ('z17', 'FC_DL_SeqStepElapsedTimeoutChk', 'DL_Algo', 'FC',
     '灌装线顺序控制步监视，本步已耗时 42 s，基准步时 30 s，低温工况系数 1.25，固定余量 3 s，求允许步时与剩余时间（s）并判是否超时。',
     ['顺序控制', '步监视', '超时'], {'rElapsed': 42.0, 'rBase': 30.0, 'rFac': 1.25, 'rMargin': 3.0}),

    ('z18', 'FC_DL_AgitatorScaleupImpellerSpeedCalc', 'DL_Process', 'FC',
     '发酵罐搅拌放大核算，中试罐桨径 0.30 m、转速 150 r/min，放大罐桨径 1.20 m，按恒单位体积功率准则求放大转速（r/min）与中试叶端速度（m/s）并判是否超 5.5 m/s 剪切限。',
     ['搅拌', '放大', '叶端速度'], {'rN1': 150.0, 'rD1': 0.30, 'rD2': 1.20}),

    ('z19', 'FC_DL_RingBufferWrapIndexChk', 'DL_Algo', 'FC',
     '趋势记录环形缓冲游标核算，累计写入 12 500 条，缓冲容量 4 096 条，求已覆盖圈数、当前有效条数（条）并判是否发生过覆盖（覆盖后最旧数据不可回溯）。',
     ['数据结构', '环形缓冲', '覆盖'], {'rWrites': 12500, 'rCap': 4096}),

    ('z20', 'FC_DL_FilterAttenPhaseTradeoffCalc', 'DL_Algo', 'FC',
     '压力变送器一阶低通滤波参数核算，脉动主频 2.0 Hz，滤波时间常数 50 ms，求幅值衰减比与相位滞后（deg）并判衰减比是否仍在 0.9 以上可用带内。',
     ['低通滤波', '衰减比', '时间常数'], {'rF': 2.0, 'rTau': 0.05}),
]
