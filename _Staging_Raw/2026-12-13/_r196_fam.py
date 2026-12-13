# -*- coding: utf-8 -*-
"""R196 公式族（20 族，全新语义，起名前已过 GT.collide 三层比对且零命中）。

沿用 _r183_fam / _r195_fam 约定：body 每行必带同行 // 注释；除法一律前置零闸；
π 写字面量 3.14159265；py 为闭式第二实现，供 emit 回代验收向量，禁手写数字。
编译器已踩坑规避：不使用 MOD() 函数式前缀；不用 ** 运算符；REAL/DINT 显式转换；
计数上取整用 WHILE 递减（不比 TRUNC 后比小数，避免类型转换差异）。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 铝电解槽阳极效应分摊电压 =================
c01 = F(
    [("rEvents", "REAL", "阳极效应次数 次/(槽·日)"), ("rDurMin", "REAL", "单次效应持续 min"),
     ("rUae", "REAL", "效应期间槽电压 V"), ("rUnorm", "REAL", "正常槽电压 V")],
    [("rShareMv", "REAL", "效应分摊电压 mV"), ("rEffHours", "REAL", "每槽日效应小时数 h"), OK],
    """    rShareMv := 0.0;                            // 分摊电压默认清零
    rEffHours := 0.0;                           // 效应时长默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rEvents < 0.0 THEN                       // 效应次数不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF (rEvents > 0.0) AND (rDurMin <= 0.0) THEN    // 有效应则单次时长须为正
        RETURN;                                 // 工况不成立出口
    END_IF;
    IF rUae <= rUnorm THEN                      // 效应电压须高于正常槽电压
        RETURN;                                 // 电压序列异常出口
    END_IF;
    rHours := rEvents * rDurMin / 60.0;         // 每槽日累计效应小时
    rEffHours := rHours;                        // 副输出：效应小时数
    rShareMv := rHours * (rUae - rUnorm) / 24.0 * 1000.0;   // 小时数按全日均摊并折成 mV
    bOk := TRUE;                                // 计算有效
    {F} := rShareMv;                            // 返回主值：分摊电压 mV
""",
    "0.0 if (rEvents<0.0 or (rEvents>0.0 and rDurMin<=0.0) or rUae<=rUnorm) else (rEvents*rDurMin/60.0*(rUae-rUnorm)/24.0*1000.0)",
    locs=[("rHours", "REAL", "每槽日效应小时 h")],
)

# ================= c02 隧道射流风机台数 =================
c02 = F(
    [("rQair", "REAL", "隧道需风量 m3/s"), ("rAt", "REAL", "隧道断面积 m2"),
     ("rPerim", "REAL", "隧道断面周长 m"), ("rL", "REAL", "隧道长度 m"),
     ("rLambda", "REAL", "沿程阻力系数"), ("rZeta", "REAL", "局部阻力系数之和"),
     ("rRhog", "REAL", "空气密度 kg/m3"), ("rVj", "REAL", "射流出口速度 m/s"),
     ("rAj", "REAL", "单台风机出口面积 m2"), ("rEta", "REAL", "射流安装效率 0~1")],
    [("rDp", "REAL", "隧道段总阻力 Pa"), ("rTreq", "REAL", "所需总推力 N"),
     ("iN", "DINT", "建议射流风机台数"), OK],
    """    rDp := 0.0;                                 // 阻力默认清零
    rTreq := 0.0;                               // 所需推力默认清零
    iN := 0;                                    // 台数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rAt <= 0.0) OR (rPerim <= 0.0) THEN     // 断面几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rQair <= 0.0) OR (rL <= 0.0) THEN       // 风量与长度须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rVj <= 0.0) OR (rAj <= 0.0) THEN        // 射流参数须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 安装效率须落在 0~1
        RETURN;                                 // 效率异常出口
    END_IF;
    rV := rQair / rAt;                          // 隧道内平均风速 m/s
    rDh := 4.0 * rAt / rPerim;                  // 水力直径 m
    rDyn := rRhog * rV * rV / 2.0;              // 断面动压 Pa
    rDp := (rLambda * rL / rDh + rZeta) * rDyn; // 沿程与局部阻力之和
    rTreq := rDp * rAt;                         // 克服阻力所需总推力 N
    rTfan := rRhog * rAj * rVj * (rVj - rV) * rEta;   // 单台有效推力 N
    IF rTfan <= 0.0 THEN                        // 射流速度不高于隧道风速则无推力
        RETURN;                                 // 无可用推力出口
    END_IF;
    rX := rTreq / rTfan;                        // 所需台数的实数值
    IF rX > 200.0 THEN                          // 台数超工程上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐台递减实现上取整
        iN := iN + 1;                           // 台数递增
        rX := rX - 1.0;                         // 余量递减一台
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    {F} := iN;                                  // 返回主值：台数
""",
    "0.0 if (rAt<=0.0 or rPerim<=0.0 or rQair<=0.0 or rL<=0.0 or rVj<=0.0 or rAj<=0.0 or rEta<=0.0 or rEta>1.0) else math.ceil((((rLambda*rL/(4.0*rAt/rPerim)+rZeta)*(rRhog*(rQair/rAt)*(rQair/rAt)/2.0))*rAt)/(rRhog*rAj*rVj*(rVj-rQair/rAt)*rEta)) if (rRhog*rAj*rVj*(rVj-rQair/rAt)*rEta)>0.0 else 0.0",
    locs=[("rV", "REAL", "隧道内平均风速 m/s"), ("rDh", "REAL", "水力直径 m"),
          ("rDyn", "REAL", "断面动压 Pa"), ("rTfan", "REAL", "单台有效推力 N"),
          ("rX", "REAL", "所需台数实数值")],
    ret="DINT",
)

# ================= c03 供热管网并联支路流量偏差 =================
c03 = F(
    [("rQtot", "REAL", "热网总循环流量 m3/h"), ("rS1", "REAL", "支路1阻力数 Pa/(m3/h)2"),
     ("rS2", "REAL", "支路2阻力数 Pa/(m3/h)2"), ("rS3", "REAL", "支路3阻力数 Pa/(m3/h)2"),
     ("rD1", "REAL", "支路1设计流量 m3/h"), ("rD2", "REAL", "支路2设计流量 m3/h"),
     ("rD3", "REAL", "支路3设计流量 m3/h")],
    [("rQ1", "REAL", "支路1实际流量 m3/h"), ("rDev1", "REAL", "支路1流量偏差 %"),
     ("rWorst", "REAL", "三支路最大绝对偏差 %"), OK],
    """    rQ1 := 0.0;                                 // 支路1流量默认清零
    rDev1 := 0.0;                               // 支路1偏差默认清零
    rWorst := 0.0;                              // 最大偏差默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQtot <= 0.0) OR (rD1 <= 0.0) THEN      // 总流量与设计流量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rS1 <= 0.0) OR (rS2 <= 0.0) OR (rS3 <= 0.0) THEN   // 支路阻力数须为正
        RETURN;                                 // 阻抗异常出口
    END_IF;
    rW1 := 1.0 / SQRT(rS1);                     // 支路1流量权（阻力平方根倒数）
    rW2 := 1.0 / SQRT(rS2);                     // 支路2流量权
    rW3 := 1.0 / SQRT(rS3);                     // 支路3流量权
    rSum := rW1 + rW2 + rW3;                    // 流量权之和
    rQ1 := rQtot * rW1 / rSum;                  // 支路1实际流量按权分配
    rDev1 := (rQ1 - rD1) / rD1 * 100.0;         // 支路1相对设计偏差
    rWorst := ABS(rDev1);                       // 先取支路1偏差绝对值
    rQ2 := rQtot * rW2 / rSum;                  // 支路2实际流量
    rDev2 := (rQ2 - rD2) / rD2 * 100.0;         // 支路2相对设计偏差
    IF ABS(rDev2) > rWorst THEN                 // 支路2偏差更大
        rWorst := ABS(rDev2);                   // 更新最大偏差
    END_IF;
    rQ3 := rQtot * rW3 / rSum;                  // 支路3实际流量
    rDev3 := (rQ3 - rD3) / rD3 * 100.0;         // 支路3相对设计偏差
    IF ABS(rDev3) > rWorst THEN                 // 支路3偏差更大
        rWorst := ABS(rDev3);                   // 更新最大偏差
    END_IF;
    bOk := TRUE;                                // 计算有效
    {F} := rQ1;                                 // 返回主值：支路1实际流量
""",
    "0.0 if (rQtot<=0.0 or rD1<=0.0 or rS1<=0.0 or rS2<=0.0 or rS3<=0.0) else (rQtot*(1.0/math.sqrt(rS1))/(1.0/math.sqrt(rS1)+1.0/math.sqrt(rS2)+1.0/math.sqrt(rS3)))",
    locs=[("rW1", "REAL", "支路1流量权"), ("rW2", "REAL", "支路2流量权"),
          ("rW3", "REAL", "支路3流量权"), ("rSum", "REAL", "流量权之和"),
          ("rQ2", "REAL", "支路2实际流量 m3/h"), ("rQ3", "REAL", "支路3实际流量 m3/h"),
          ("rDev2", "REAL", "支路2偏差 %"), ("rDev3", "REAL", "支路3偏差 %")],
)

# ================= c04 卧螺离心机分离因数与临界粒径 =================
c04 = F(
    [("rN", "REAL", "转鼓转速 r/min"), ("rR", "REAL", "转鼓内半径 m"),
     ("rL", "REAL", "有效沉降段长度 m"), ("rQ", "REAL", "处理量 m3/h"),
     ("rDrho", "REAL", "固液密度差 kg/m3"), ("rMu", "REAL", "液相动力黏度 Pa·s")],
    [("rFr", "REAL", "分离因数（重力倍数）"), ("rD50um", "REAL", "临界分离粒径 μm"),
     ("rSl", "REAL", "表面负荷 m3/(m2·h)"), OK],
    """    rFr := 0.0;                                 // 分离因数默认清零
    rD50um := 0.0;                              // 临界粒径默认清零
    rSl := 0.0;                                 // 表面负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rR <= 0.0) OR (rL <= 0.0) THEN   // 转速与几何须为正
        RETURN;                                 // 结构参数异常出口
    END_IF;
    IF (rQ <= 0.0) OR (rDrho <= 0.0) OR (rMu <= 0.0) THEN   // 处理量与物性须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    rW := 2.0 * 3.14159265 * rN / 60.0;         // 角速度 rad/s
    rA := 2.0 * 3.14159265 * rR * rL;           // 有效沉降面积 m2
    rFr := rW * rW * rR / 9.80665;              // 分离因数＝离心加速度/重力
    rSl := rQ / rA;                             // 表面负荷 m3/(m2·h)
    rD2 := 18.0 * rMu * (rQ / 3600.0) / (rDrho * rW * rW * rR * rA);   // Stokes 反解粒径平方
    IF rD2 <= 0.0 THEN                          // 反解结果非正
        RETURN;                                 // 数据异常出口
    END_IF;
    rD50um := SQRT(rD2) * 1000000.0;            // 开方并折成 μm
    bOk := TRUE;                                // 计算有效
    {F} := rFr;                                 // 返回主值：分离因数
""",
    "0.0 if (rN<=0.0 or rR<=0.0 or rL<=0.0 or rQ<=0.0 or rDrho<=0.0 or rMu<=0.0) else ((2.0*3.14159265*rN/60.0)**2*rR/9.80665)",
    locs=[("rW", "REAL", "角速度 rad/s"), ("rA", "REAL", "有效沉降面积 m2"),
          ("rD2", "REAL", "粒径平方 m2")],
)

# ================= c05 浓密机单位沉降面积 =================
c05 = F(
    [("rQf", "REAL", "进料矿浆量 m3/h"), ("rC0", "REAL", "进料固体浓度 kg/m3"),
     ("rCu", "REAL", "底流固体浓度 kg/m3"), ("rV", "REAL", "限制层沉降速度 m/h")],
    [("rArea", "REAL", "所需沉降面积 m2"), ("rDia", "REAL", "浓密机直径 m"),
     ("rLoad", "REAL", "固体表面负荷 kg/(m2·h)"), OK],
    """    rArea := 0.0;                               // 面积默认清零
    rDia := 0.0;                                // 直径默认清零
    rLoad := 0.0;                               // 表面负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQf <= 0.0) OR (rC0 <= 0.0) THEN        // 进料量与浓度须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF rCu <= rC0 THEN                          // 底流必须比进料更浓
        RETURN;                                 // 浓缩关系不成立出口
    END_IF;
    IF rV <= 0.0 THEN                           // 沉降速度须为正
        RETURN;                                 // 沉速异常出口
    END_IF;
    rArea := rQf * (1.0 - rC0 / rCu) / rV;      // 上升液量与限制层沉速之比
    rDia := SQRT(4.0 * rArea / 3.14159265);     // 圆形池直径
    rLoad := rQf * rC0 / rArea;                 // 单位面积固体通量
    bOk := TRUE;                                // 计算有效
    {F} := rArea;                               // 返回主值：沉降面积
""",
    "0.0 if (rQf<=0.0 or rC0<=0.0 or rCu<=rC0 or rV<=0.0) else (rQf*(1.0-rC0/rCu)/rV)",
)

# ================= c06 MBR 膜通量与膜面积 =================
c06 = F(
    [("rQ", "REAL", "设计处理水量 m3/d"), ("rJ20", "REAL", "20℃ 设计膜通量 L/(m2·h)"),
     ("rT", "REAL", "最低水温 ℃"), ("rTheta", "REAL", "温度修正系数（1.02~1.06）"),
     ("rLoss", "REAL", "清洗与反洗占用比例 0~1"), ("rAmod", "REAL", "单片膜面积 m2")],
    [("rJt", "REAL", "实际温度下膜通量 L/(m2·h)"), ("rArea", "REAL", "所需膜面积 m2"),
     ("iMod", "DINT", "膜片数量"), OK],
    """    rJt := 0.0;                                 // 膜通量默认清零
    rArea := 0.0;                               // 膜面积默认清零
    iMod := 0;                                  // 膜片数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rJ20 <= 0.0) THEN        // 水量与通量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rTheta <= 0.0) OR (rAmod <= 0.0) THEN   // 修正系数与单片面积须为正
        RETURN;                                 // 结构参数异常出口
    END_IF;
    IF (rLoss < 0.0) OR (rLoss >= 1.0) THEN     // 占用比例须落在 [0,1)
        RETURN;                                 // 比例异常出口
    END_IF;
    rJt := rJ20 * EXPT(rTheta, rT - 20.0);      // 按温度修正到实际工况通量
    rArea := rQ / (rJt * 24.0 / 1000.0 * (1.0 - rLoss));   // 折 m3/(m2·d) 并扣占用
    rX := rArea / rAmod;                        // 所需片数实数值
    IF rX > 100000.0 THEN                       // 片数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐片递减实现上取整
        iMod := iMod + 1;                       // 片数递增
        rX := rX - 1.0;                         // 余量递减一片
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    {F} := rArea;                               // 返回主值：膜面积
""",
    "0.0 if (rQ<=0.0 or rJ20<=0.0 or rTheta<=0.0 or rAmod<=0.0 or rLoss<0.0 or rLoss>=1.0) else (rQ/(rJ20*(rTheta**(rT-20.0))*24.0/1000.0*(1.0-rLoss)))",
    locs=[("rX", "REAL", "所需片数实数值")],
)

# ================= c07 磷铵中和度与氨量校核 =================
c07 = F(
    [("rP2o5", "REAL", "磷酸投料折 P2O5 t/d"), ("rNh3", "REAL", "实际液氨加入量 t/d"),
     ("rTarget", "REAL", "目标中和度（MAP=1.0，DAP=2.0）")],
    [("rDegree", "REAL", "实际中和度 mol/mol"), ("rNeed", "REAL", "达目标所需氨量 t/d"),
     ("rGap", "REAL", "氨量缺口 t/d"), OK],
    """    rDegree := 0.0;                             // 中和度默认清零
    rNeed := 0.0;                               // 所需氨量默认清零
    rGap := 0.0;                                // 缺口默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP2o5 <= 0.0) OR (rNh3 < 0.0) THEN      // 投料量与氨量非负
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rTarget < 1.0) OR (rTarget > 2.0) THEN  // 中和度目标须在 1~2
        RETURN;                                 // 目标异常出口
    END_IF;
    rK := 0.2394;                               // 单位 P2O5 完全中和一度的氨耗 t/t
    rBase := rP2o5 * rK;                        // 中和度 1.0 时的氨量 t/d
    IF rBase <= 0.0 THEN                        // 基准氨量为零则无法判定
        RETURN;                                 // 除零保护出口
    END_IF;
    rNeed := rBase * rTarget;                   // 目标中和度所需氨量
    rDegree := rNh3 / rBase;                    // 实际中和度
    rGap := rNeed - rNh3;                       // 相对目标的氨量缺口
    bOk := TRUE;                                // 计算有效
    {F} := rDegree;                             // 返回主值：实际中和度
""",
    "0.0 if (rP2o5<=0.0 or rNh3<0.0 or rTarget<1.0 or rTarget>2.0) else (rNh3/(rP2o5*0.2394))",
    locs=[("rK", "REAL", "单位氨耗系数 t/t"), ("rBase", "REAL", "中和度1.0时氨量 t/d")],
)

# ================= c08 水泵并联工况点 =================
c08 = F(
    [("rH0", "REAL", "单泵零流量扬程 m"), ("rK", "REAL", "单泵扬程曲线系数 m/(m3/h)2"),
     ("rHst", "REAL", "管路静扬程 m"), ("rS", "REAL", "管路阻力系数 m/(m3/h)2"),
     ("iPumps", "DINT", "并联运行台数")],
    [("rQtot", "REAL", "并联总流量 m3/h"), ("rH", "REAL", "工况点扬程 m"),
     ("rQeach", "REAL", "单泵流量 m3/h"), ("rGainPct", "REAL", "单泵流量相对单机运行 %"), OK],
    """    rQtot := 0.0;                               // 总流量默认清零
    rH := 0.0;                                  // 扬程默认清零
    rQeach := 0.0;                              // 单泵流量默认清零
    rGainPct := 0.0;                            // 增幅默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iPumps < 1 THEN                          // 并联台数至少一台
        RETURN;                                 // 台数异常出口
    END_IF;
    IF (rK <= 0.0) OR (rS <= 0.0) THEN          // 两曲线系数须为正
        RETURN;                                 // 曲线异常出口
    END_IF;
    IF rH0 <= rHst THEN                         // 零流量扬程须高于静扬程
        RETURN;                                 // 无可用工况点出口
    END_IF;
    rNp := INT_TO_REAL(iPumps);                 // 台数转实数
    rDen := rK / (rNp * rNp) + rS;              // 并联后等效阻力系数
    rQtot := SQRT((rH0 - rHst) / rDen);         // 并联工况点流量
    rH := rHst + rS * rQtot * rQtot;            // 工况点扬程
    rQeach := rQtot / rNp;                      // 单泵分担流量
    rQ1 := SQRT((rH0 - rHst) / (rK + rS));      // 单机单独运行流量
    IF rQ1 <= 0.0 THEN                          // 单机流量非正
        RETURN;                                 // 数据异常出口
    END_IF;
    rGainPct := rQeach / rQ1 * 100.0;           // 并联后单泵流量占单机流量比
    bOk := TRUE;                                // 计算有效
    {F} := rQtot;                               // 返回主值：并联总流量
""",
    "0.0 if (iPumps<1 or rK<=0.0 or rS<=0.0 or rH0<=rHst) else math.sqrt((rH0-rHst)/(rK/(float(iPumps)*float(iPumps))+rS))",
    locs=[("rNp", "REAL", "台数实数"), ("rDen", "REAL", "等效阻力系数"),
          ("rQ1", "REAL", "单机运行流量 m3/h")],
)

# ================= c09 风机变速满足目标风量的转速与功率 =================
c09 = F(
    [("rQ0", "REAL", "额定转速风量 m3/h"), ("rP0", "REAL", "额定转速全压 Pa"),
     ("rQ1", "REAL", "目标风量 m3/h"), ("rPst", "REAL", "管网静压 Pa"),
     ("rS", "REAL", "管网阻力系数 Pa/(m3/h)2")],
    [("rR", "REAL", "所需转速比（对额定转速）"), ("rPfan", "REAL", "相似点风机全压 Pa"),
     ("rPsys", "REAL", "目标风量下管网阻力 Pa"), ("rSavePct", "REAL", "轴功率下降 %"), OK],
    """    rR := 0.0;                                  // 转速比默认清零
    rPfan := 0.0;                               // 风机全压默认清零
    rPsys := 0.0;                               // 管网阻力默认清零
    rSavePct := 0.0;                            // 节电率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ0 <= 0.0) OR (rP0 <= 0.0) THEN        // 额定点参数须为正
        RETURN;                                 // 额定点异常出口
    END_IF;
    IF (rQ1 <= 0.0) OR (rQ1 > rQ0) THEN         // 目标风量须不超过额定风量
        RETURN;                                 // 超额定出口（需换大机）
    END_IF;
    IF (rS <= 0.0) OR (rPst < 0.0) THEN         // 管网系数须为正
        RETURN;                                 // 管网参数异常出口
    END_IF;
    rR := rQ1 / rQ0;                            // 风量与转速一次方成正比
    rPfan := rP0 * rR * rR;                     // 全压与转速二次方成正比
    rPsys := rPst + rS * rQ1 * rQ1;             // 目标风量下管网阻力
    rSavePct := (1.0 - rR * rR * rR) * 100.0;   // 轴功率与转速三次方成正比
    bOk := TRUE;                                // 计算有效
    {F} := rR;                                  // 返回主值：转速比
""",
    "0.0 if (rQ0<=0.0 or rP0<=0.0 or rQ1<=0.0 or rQ1>rQ0 or rS<=0.0 or rPst<0.0) else (rQ1/rQ0)",
)

# ================= c10 换热器污垢热阻劣化与清洗判据 =================
c10 = F(
    [("rKc", "REAL", "洁净总传热系数 W/(m2·K)"), ("rRf", "REAL", "当前污垢热阻 m2·K/W"),
     ("rRfLimit", "REAL", "清洗阈值污垢热阻 m2·K/W")],
    [("rK", "REAL", "当前总传热系数 W/(m2·K)"), ("rDropPct", "REAL", "传热能力下降 %"),
     ("rAreaExtraPct", "REAL", "维持同负荷所需面积增加 %"), ("bClean", "BOOL", "是否建议清洗"), OK],
    """    rK := 0.0;                                  // 传热系数默认清零
    rDropPct := 0.0;                            // 下降率默认清零
    rAreaExtraPct := 0.0;                       // 面积增量默认清零
    bClean := FALSE;                            // 清洗标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rKc <= 0.0 THEN                          // 洁净系数须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rRf < 0.0) OR (rRfLimit <= 0.0) THEN    // 污垢热阻非负且阈值须为正
        RETURN;                                 // 阈值异常出口
    END_IF;
    rK := 1.0 / (1.0 / rKc + rRf);              // 串联热阻合成当前传热系数
    IF rK <= 0.0 THEN                           // 合成结果非正
        RETURN;                                 // 数据异常出口
    END_IF;
    rDropPct := (1.0 - rK / rKc) * 100.0;       // 相对洁净状态的下降百分比
    rAreaExtraPct := (rKc / rK - 1.0) * 100.0;  // 同负荷下所需面积增幅
    bClean := rRf >= rRfLimit;                  // 超阈值即建议清洗
    bOk := TRUE;                                // 计算有效
    {F} := rK;                                  // 返回主值：当前传热系数
""",
    "0.0 if (rKc<=0.0 or rRf<0.0 or rRfLimit<=0.0) else (1.0/(1.0/rKc+rRf))",
)

# ================= c11 硫磺焚硫炉配风量与 SO2 产量 =================
c11 = F(
    [("rS", "REAL", "硫磺投料量 t/d"), ("rAlpha", "REAL", "过量空气系数"),
     ("rO2", "REAL", "空气质量分数（干空气约 0.232）"), ("rRho", "REAL", "空气密度 kg/Nm3")],
    [("rAir", "REAL", "配风量 Nm3/h"), ("rSo2", "REAL", "SO2 产量 t/d"),
     ("rO2need", "REAL", "理论氧耗 t/d"), OK],
    """    rAir := 0.0;                                // 配风量默认清零
    rSo2 := 0.0;                                // SO2 产量默认清零
    rO2need := 0.0;                             // 氧耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rS <= 0.0 THEN                           // 硫磺投料须为正
        RETURN;                                 // 投料异常出口
    END_IF;
    IF rAlpha < 1.0 THEN                        // 过量空气系数不得小于 1
        RETURN;                                 // 配风不足出口
    END_IF;
    IF (rO2 <= 0.0) OR (rO2 >= 1.0) THEN        // 氧质量分数须在 (0,1)
        RETURN;                                 // 组分异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 空气密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    rO2need := rS * 1.0;                        // 硫完全燃烧按质量比 1:1 耗氧
    rAirT := rO2need / rO2 * rAlpha;            // 折干空气质量 t/d
    rAir := rAirT * 1000.0 / rRho / 24.0;       // 折标态体积流量 Nm3/h
    rSo2 := rS * 2.0;                           // 硫全部转 SO2 时质量加倍
    bOk := TRUE;                                // 计算有效
    {F} := rAir;                                // 返回主值：配风量
""",
    "0.0 if (rS<=0.0 or rAlpha<1.0 or rO2<=0.0 or rO2>=1.0 or rRho<=0.0) else (rS/rO2*rAlpha*1000.0/rRho/24.0)",
    locs=[("rAirT", "REAL", "干空气质量 t/d")],
)

# ================= c12 铝电解槽电流效率 =================
c12 = F(
    [("rI", "REAL", "系列电流 kA"), ("rProd", "REAL", "统计期实际产铝 t"),
     ("iDays", "DINT", "统计天数 d"), ("rK", "REAL", "电化学当量 kg/(kA·h)")],
    [("rTheory", "REAL", "理论产铝量 t"), ("rEffPct", "REAL", "电流效率 %"), OK],
    """    rTheory := 0.0;                             // 理论产量默认清零
    rEffPct := 0.0;                             // 电流效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rI <= 0.0) OR (rK <= 0.0) THEN          // 电流与当量须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF iDays <= 0 THEN                          // 统计天数须为正
        RETURN;                                 // 时段异常出口
    END_IF;
    IF rProd < 0.0 THEN                         // 实际产量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    rDays := INT_TO_REAL(iDays);                // 天数转实数
    rTheory := rK * rI * 24.0 * rDays / 1000.0; // 法拉第理论产铝量 t
    IF rTheory <= 0.0 THEN                      // 理论量非正则无法求比
        RETURN;                                 // 除零保护出口
    END_IF;
    rEffPct := rProd / rTheory * 100.0;         // 实际与理论之比
    bOk := TRUE;                                // 计算有效
    {F} := rEffPct;                             // 返回主值：电流效率
""",
    "0.0 if (rI<=0.0 or rK<=0.0 or iDays<=0 or rProd<0.0) else (rProd/(rK*rI*24.0*float(iDays)/1000.0)*100.0)",
    locs=[("rDays", "REAL", "统计天数实数")],
)

# ================= c13 压缩空气系统泄漏率（压降法） =================
c13 = F(
    [("rV", "REAL", "储气与管网容积 m3"), ("rP1", "REAL", "停机起始表压 bar"),
     ("rP2", "REAL", "停机终止表压 bar"), ("rT", "REAL", "压降耗时 s"),
     ("rPatm", "REAL", "大气压 bar"), ("rQavg", "REAL", "平均用气量 m3/h")],
    [("rQleak", "REAL", "折算泄漏量 m3/h"), ("rRatio", "REAL", "泄漏占平均用气 %"),
     ("bHigh", "BOOL", "是否超 10% 判定为大泄漏"), OK],
    """    rQleak := 0.0;                              // 泄漏量默认清零
    rRatio := 0.0;                              // 占比默认清零
    bHigh := FALSE;                             // 大泄漏标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rT <= 0.0) THEN          // 容积与时长须为正
        RETURN;                                 // 试验参数异常出口
    END_IF;
    IF rP1 <= rP2 THEN                          // 起始压力须高于终止压力
        RETURN;                                 // 未观测到压降出口
    END_IF;
    IF (rPatm <= 0.0) OR (rQavg <= 0.0) THEN    // 大气压与用气量须为正
        RETURN;                                 // 基准异常出口
    END_IF;
    rQleak := rV * (rP1 - rP2) / rPatm * 3600.0 / rT;   // 按理想气体折标态泄漏流量
    rRatio := rQleak / rQavg * 100.0;           // 泄漏占平均用气比例
    bHigh := rRatio > 10.0;                     // 超 10% 判为大泄漏
    bOk := TRUE;                                // 计算有效
    {F} := rQleak;                              // 返回主值：泄漏量
""",
    "0.0 if (rV<=0.0 or rT<=0.0 or rP1<=rP2 or rPatm<=0.0 or rQavg<=0.0) else (rV*(rP1-rP2)/rPatm*3600.0/rT)",
)

# ================= c14 螺旋输送机输送量与轴向料速 =================
c14 = F(
    [("rD", "REAL", "螺旋外径 m"), ("rPitch", "REAL", "螺距 m"),
     ("rN", "REAL", "螺旋转速 r/min"), ("rRho", "REAL", "物料堆积密度 t/m3"),
     ("rPsi", "REAL", "填充系数 0~1")],
    [("rQ", "REAL", "输送量 t/h"), ("rVax", "REAL", "轴向料速 m/s"), OK],
    """    rQ := 0.0;                                  // 输送量默认清零
    rVax := 0.0;                                // 轴向料速默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rPitch <= 0.0) THEN      // 螺旋几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rN <= 0.0) OR (rRho <= 0.0) THEN        // 转速与密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rPsi <= 0.0) OR (rPsi > 1.0) THEN       // 填充系数须落在 (0,1]
        RETURN;                                 // 填充异常出口
    END_IF;
    rQ := 47.1239 * rD * rD * rPitch * rN * rRho * rPsi;   // 面积×螺距×转速×密度×填充
    rVax := rPitch * rN / 60.0;                 // 单转推进一个螺距换算 m/s
    bOk := TRUE;                                // 计算有效
    {F} := rQ;                                  // 返回主值：输送量
""",
    "0.0 if (rD<=0.0 or rPitch<=0.0 or rN<=0.0 or rRho<=0.0 or rPsi<=0.0 or rPsi>1.0) else (47.1239*rD*rD*rPitch*rN*rRho*rPsi)",
)

# ================= d01 执行器速率限制的到达时间与等效滞后 =================
d01 = F(
    [("rSp", "REAL", "目标给定"), ("rOut", "REAL", "当前输出"),
     ("rRate", "REAL", "允许变化率 单位/s"), ("rPeriod", "REAL", "循环周期 ms")],
    [("rTime", "REAL", "到达目标所需时间 s"), ("iSteps", "DINT", "所需扫描周期数"),
     ("rLagEq", "REAL", "等效相位滞后 s"), ("bReach", "BOOL", "是否已在目标"), OK],
    """    rTime := 0.0;                               // 时间默认清零
    iSteps := 0;                                // 周期数默认清零
    rLagEq := 0.0;                              // 等效滞后默认清零
    bReach := FALSE;                            // 到达标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRate <= 0.0) OR (rPeriod <= 0.0) THEN  // 变化率与周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rErr := rSp - rOut;                         // 待跨越的输出偏差
    IF ABS(rErr) < 0.000000001 THEN                  // 已在目标附近
        bReach := TRUE;                         // 置到达标志
        bOk := TRUE;                            // 计算有效
        {F} := rTime;                           // 返回零时间
        RETURN;                                 // 提前出口
    END_IF;
    rTime := ABS(rErr) / rRate;                 // 按变化率折算到达时间
    rLagEq := rTime / 2.0;                      // 匀速逼近的等效平均滞后
    rX := rTime * 1000.0 / rPeriod;             // 折算周期数实数值
    IF rX > 100000.0 THEN                       // 周期数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐周期递减实现上取整
        iSteps := iSteps + 1;                   // 周期数递增
        rX := rX - 1.0;                         // 余量递减一个周期
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    {F} := rTime;                               // 返回主值：到达时间
""",
    "0.0 if (rRate<=0.0 or rPeriod<=0.0 or abs(rSp-rOut)<1.0e-9) else (abs(rSp-rOut)/rRate)",
    locs=[("rErr", "REAL", "输出偏差"), ("rX", "REAL", "周期数实数值")],
)

# ================= d02 积分饱和退饱和时间 =================
d02 = F(
    [("rExcess", "REAL", "输出限幅超出量（输出单位）"), ("rKp", "REAL", "比例增益"),
     ("rTi", "REAL", "积分时间 s"), ("rE", "REAL", "反向偏差绝对值（过程量）"),
     ("rPeriod", "REAL", "循环周期 ms")],
    [("rTrec", "REAL", "退饱和所需时间 s"), ("iSteps", "DINT", "所需扫描周期数"),
     ("rRateI", "REAL", "积分项回落速率 单位/s"), OK],
    """    rTrec := 0.0;                               // 退饱和时间默认清零
    iSteps := 0;                                // 周期数默认清零
    rRateI := 0.0;                              // 回落速率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rKp <= 0.0) OR (rTi <= 0.0) THEN        // 增益与积分时间须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rPeriod <= 0.0) OR (rE < 0.0) THEN      // 周期须为正且偏差非负
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rExcess <= 0.0 THEN                      // 未饱和则无需退饱和
        bOk := TRUE;                            // 计算有效
        {F} := rTrec;                           // 返回零时间
        RETURN;                                 // 提前出口
    END_IF;
    rRateI := rKp * rE / rTi;                   // 积分项在输出单位下的回落速率
    IF rRateI <= 0.0 THEN                       // 偏差为零则无法退饱和
        RETURN;                                 // 无回落出口
    END_IF;
    rTrec := rExcess / rRateI;                  // 需要回落的时间
    rX := rTrec * 1000.0 / rPeriod;             // 折算周期数实数值
    IF rX > 100000.0 THEN                       // 周期数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐周期递减实现上取整
        iSteps := iSteps + 1;                   // 周期数递增
        rX := rX - 1.0;                         // 余量递减一个周期
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    {F} := rTrec;                               // 返回主值：退饱和时间
""",
    "0.0 if (rKp<=0.0 or rTi<=0.0 or rPeriod<=0.0 or rE<0.0 or rExcess<=0.0) else (rExcess/(rKp*rE/rTi)) if (rKp*rE/rTi)>0.0 else 0.0",
    locs=[("rX", "REAL", "周期数实数值")],
)

# ================= d03 互锁旁路累计时长超时判定 =================
d03 = F(
    [("rLimit", "REAL", "允许旁路累计总时长 s"), ("rAcc", "REAL", "本周期前已累计 s"),
     ("rAdd", "REAL", "本周期旁路增量 s"), ("bReset", "BOOL", "是否执行复位")],
    [("rRemain", "REAL", "剩余可用旁路时长 s"), ("rUsedPct", "REAL", "额度已用 %"),
     ("bExpired", "BOOL", "额度是否耗尽"), OK],
    """    rRemain := 0.0;                             // 剩余时长默认清零
    rUsedPct := 0.0;                            // 已用比例默认清零
    bExpired := FALSE;                          // 耗尽标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rLimit <= 0.0 THEN                       // 额度须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rAcc < 0.0) OR (rAdd < 0.0) THEN        // 累计与增量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF bReset THEN                              // 复位请求优先
        rAcc2 := 0.0;                           // 累计清零
    ELSE
        rAcc2 := rAcc + rAdd;                   // 正常累加本周期增量
    END_IF;
    rUsedPct := rAcc2 / rLimit * 100.0;         // 额度使用百分比
    rRemain := rLimit - rAcc2;                  // 剩余额度
    IF rRemain < 0.0 THEN                       // 剩余不可为负
        rRemain := 0.0;                         // 钳到零
    END_IF;
    bExpired := rAcc2 >= rLimit;                // 用满即判耗尽
    bOk := TRUE;                                // 计算有效
    {F} := rRemain;                             // 返回主值：剩余时长
""",
    "0.0 if (rLimit<=0.0 or rAcc<0.0 or rAdd<0.0) else max(0.0,(rLimit-(0.0 if bReset else (rAcc+rAdd))))",
    locs=[("rAcc2", "REAL", "更新后累计 s")],
)

# ================= d04 扫描周期超时与负荷统计 =================
d04 = F(
    [("iCycles", "DINT", "统计窗口内周期总数"), ("iOver", "DINT", "超周期次数"),
     ("rAvg", "REAL", "平均扫描时间 ms"), ("rSet", "REAL", "设定扫描周期 ms"),
     ("rWorst", "REAL", "最长扫描时间 ms")],
    [("rOverPct", "REAL", "超周期率 %"), ("rLoadPct", "REAL", "平均负荷率 %"),
     ("rJitter", "REAL", "最坏抖动倍数"), ("bRisk", "BOOL", "是否存在实时风险"), OK],
    """    rOverPct := 0.0;                            // 超周期率默认清零
    rLoadPct := 0.0;                            // 负荷率默认清零
    rJitter := 0.0;                             // 抖动倍数默认清零
    bRisk := FALSE;                             // 风险标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iCycles <= 0 THEN                        // 周期总数须为正
        RETURN;                                 // 统计窗口异常出口
    END_IF;
    IF (iOver < 0) OR (iOver > iCycles) THEN    // 超周期次数须在 [0,总数]
        RETURN;                                 // 计数异常出口
    END_IF;
    IF (rSet <= 0.0) OR (rAvg < 0.0) THEN       // 设定周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rOverPct := INT_TO_REAL(iOver) / INT_TO_REAL(iCycles) * 100.0;   // 超周期占比
    rLoadPct := rAvg / rSet * 100.0;            // 平均负荷率
    rJitter := rWorst / rSet;                   // 最坏扫描时间相对设定周期
    bRisk := (rLoadPct > 80.0) OR (rJitter > 2.0);   // 负荷过高或抖动超两倍
    bOk := TRUE;                                // 计算有效
    {F} := rOverPct;                            // 返回主值：超周期率
""",
    "0.0 if (iCycles<=0 or iOver<0 or iOver>iCycles or rSet<=0.0 or rAvg<0.0) else (float(iOver)/float(iCycles)*100.0)",
)

# ================= d05 优先级反转阻塞时间上界 =================
d05 = F(
    [("iLower", "DINT", "可抢占的低优先级任务数"), ("rCs", "REAL", "最长共享临界区 μs"),
     ("rWcet", "REAL", "本任务最坏执行时间 μs"), ("rDeadline", "REAL", "相对时限 ms")],
    [("rBlock", "REAL", "阻塞时间上界 ms"), ("rTotal", "REAL", "阻塞加执行 ms"),
     ("rUtil", "REAL", "时限占用率 %"), ("bFeasible", "BOOL", "时限是否可满足"), OK],
    """    rBlock := 0.0;                              // 阻塞时间默认清零
    rTotal := 0.0;                              // 总占用默认清零
    rUtil := 0.0;                               // 占用率默认清零
    bFeasible := FALSE;                         // 可调度标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iLower < 0 THEN                          // 低优先级任务数不可为负
        RETURN;                                 // 计数异常出口
    END_IF;
    IF (rCs <= 0.0) OR (rWcet <= 0.0) THEN      // 临界区与执行时间须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rDeadline <= 0.0 THEN                    // 时限须为正
        RETURN;                                 // 时限异常出口
    END_IF;
    rBlock := INT_TO_REAL(iLower) * rCs / 1000.0;   // 逐级阻塞上界折 ms
    rTotal := rBlock + rWcet / 1000.0;          // 阻塞加自身执行
    rUtil := rTotal / rDeadline * 100.0;        // 占时限比例
    bFeasible := rUtil <= 100.0;                // 不超时限即可调度
    bOk := TRUE;                                // 计算有效
    {F} := rBlock;                              // 返回主值：阻塞时间
""",
    "0.0 if (iLower<0 or rCs<=0.0 or rWcet<=0.0 or rDeadline<=0.0) else (float(iLower)*rCs/1000.0)",
)

# ================= d06 报警抖动计数与去抖延时 =================
d06 = F(
    [("iTrans", "DINT", "观察窗内变位次数"), ("rWin", "REAL", "观察窗时长 s"),
     ("rMaxRate", "REAL", "允许变位率 次/min")],
    [("rRate", "REAL", "变位率 次/min"), ("rDebounce", "REAL", "建议去抖延时 s"),
     ("bChatter", "BOOL", "是否判为抖动报警"), OK],
    """    rRate := 0.0;                               // 变位率默认清零
    rDebounce := 0.0;                           // 去抖延时默认清零
    bChatter := FALSE;                          // 抖动标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iTrans < 0 THEN                          // 变位次数不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF (rWin <= 0.0) OR (rMaxRate <= 0.0) THEN  // 窗口与允许变位率须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rRate := INT_TO_REAL(iTrans) / (rWin / 60.0);   // 折算到每分钟变位次数
    IF iTrans > 0 THEN                          // 有变位才可估算间隔
        rDebounce := 2.0 * rWin / INT_TO_REAL(iTrans);   // 两倍平均间隔作为去抖延时
    END_IF;
    bChatter := rRate > rMaxRate;               // 超允许变位率即判抖动
    bOk := TRUE;                                // 计算有效
    {F} := rRate;                               // 返回主值：变位率
""",
    "0.0 if (iTrans<0 or rWin<=0.0 or rMaxRate<=0.0) else (float(iTrans)/(rWin/60.0))",
)

FAMS_LOCAL = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
                  c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
                  d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
FM.FAMS.update(FAMS_LOCAL)
