# -*- coding: utf-8 -*-
"""R192 D 段：AUTHOR 主创 6 件（origin=original-author）。
控制（史密斯预估器失配指数）/ 运动（电子齿轮脉冲当量）/
数学（三点加权最小二乘直线拟合）/ 通信（CAN 位定时、PROFIBUS DP 槽时间）/
诊断（变频器直流母线纹波）。
ST 体与 py 闭式同构；验收向量由 emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- s01 史密斯预估器三维参数失配指数
FM.FAMS["s01"] = dict(
    ins=[('rKp', 'REAL', '实际过程增益'), ('rT', 'REAL', '实际时间常数 s'), ('rL', 'REAL', '实际纯滞后 s'),
         ('rKpm', 'REAL', '预估器增益'), ('rTm', 'REAL', '预估器时间常数 s'), ('rLm', 'REAL', '预估器纯滞后 s'),
         ('rIdxMax', 'REAL', '失配指数允许上限 %')],
    outs=[('rGainErr', 'REAL', '增益失配 %'), ('rTauErr', 'REAL', '时间常数失配 %'),
          ('rLagErr', 'REAL', '滞后失配 %'), ('rIdx', 'REAL', '综合失配指数 %'), ('bOk', 'BOOL', '预估器是否仍可用')],
    locs=[],
    body="""
    rGainErr := 0.0;                             // 增益失配清零
    rTauErr := 0.0;                              // 时间常数失配清零
    rLagErr := 0.0;                              // 滞后失配清零
    rIdx := 0.0;                                 // 综合指数清零
    bOk := FALSE;                                // 默认不可用
    IF rKp = 0.0 OR rT <= 0.0 OR rL <= 0.0 THEN  // 实际模型参数非法
        RETURN;                                  // 无法算相对失配
    END_IF;
    rGainErr := (rKpm - rKp) / rKp * 100.0;      // 增益相对失配
    rTauErr := (rTm - rT) / rT * 100.0;          // 时间常数相对失配
    rLagErr := (rLm - rL) / rL * 100.0;          // 纯滞后相对失配
    rIdx := (ABS(rGainErr) + ABS(rTauErr) + ABS(rLagErr)) / 3.0;  // 三项等权平均
    IF rIdx <= rIdxMax THEN                      // 失配在允许范围
        bOk := TRUE;                             // 预估器仍可用
    END_IF;
    {F} := rIdx;                                 // 返回综合失配指数
""",
    py="0.0 if (rKp==0.0 or rT<=0.0 or rL<=0.0) else (abs((rKpm-rKp)/rKp*100.0)+abs((rTm-rT)/rT*100.0)+abs((rLm-rL)/rL*100.0))/3.0",
    ret="REAL",
)

# ---- s02 电子齿轮比与脉冲当量
FM.FAMS["s02"] = dict(
    ins=[('rEnc', 'REAL', '编码器分辨率 pulse/rev'), ('rPitch', 'REAL', '丝杠导程 mm/rev'),
         ('rRatio', 'REAL', '减速比（电机/负载）'), ('rV', 'REAL', '目标进给速度 mm/s')],
    outs=[('rRes', 'REAL', '脉冲当量 mm/pulse'), ('rFreq', 'REAL', '指令脉冲频率 kHz'),
          ('rRate', 'REAL', '每秒脉冲数 pulse/s'), ('bOk', 'BOOL', '频率是否在控制器能力内')],
    locs=[],
    body="""
    rRes := 0.0;                                 // 脉冲当量清零
    rFreq := 0.0;                                // 频率清零
    rRate := 0.0;                                // 脉冲速率清零
    bOk := FALSE;                                // 默认超能力
    IF rEnc <= 0.0 THEN                          // 分辨率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPitch <= 0.0 THEN                        // 导程非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRatio <= 0.0 THEN                        // 减速比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV <= 0.0 THEN                            // 速度非正
        RETURN;                                  // 无进给需求
    END_IF;
    rRes := rPitch / (rEnc * rRatio);            // 每脉冲负载位移
    rRate := rV / rRes;                          // 每秒所需脉冲
    rFreq := rRate / 1000.0;                     // 折 kHz
    IF rFreq <= 500.0 THEN                       // 常见脉冲口上限 500 kHz
        bOk := TRUE;                             // 可直发脉冲
    END_IF;
    {F} := rRes;                                 // 返回脉冲当量
""",
    py="0.0 if (rEnc<=0.0 or rPitch<=0.0 or rRatio<=0.0 or rV<=0.0) else rPitch/(rEnc*rRatio)",
    ret="REAL",
)

# ---- s03 三点加权最小二乘直线拟合
FM.FAMS["s03"] = dict(
    ins=[('rX1', 'REAL', '第 1 点自变量'), ('rY1', 'REAL', '第 1 点因变量'), ('rW1', 'REAL', '第 1 点权重'),
         ('rX2', 'REAL', '第 2 点自变量'), ('rY2', 'REAL', '第 2 点因变量'), ('rW2', 'REAL', '第 2 点权重'),
         ('rX3', 'REAL', '第 3 点自变量'), ('rY3', 'REAL', '第 3 点因变量'), ('rW3', 'REAL', '第 3 点权重')],
    outs=[('rSlope', 'REAL', '拟合斜率'), ('rIcpt', 'REAL', '拟合截距'),
          ('rMaxRes', 'REAL', '最大残差'), ('bOk', 'BOOL', '拟合是否可解')],
    locs=[('rSw', 'REAL', '权重和'), ('rSwx', 'REAL', '加权 x 和'), ('rSwy', 'REAL', '加权 y 和'),
          ('rSwxx', 'REAL', '加权 x2 和'), ('rSwxy', 'REAL', '加权 xy 和'),
          ('rDen', 'REAL', '法方程行列式'), ('rE1', 'REAL', '残差 1'), ('rE2', 'REAL', '残差 2'),
          ('rE3', 'REAL', '残差 3')],
    body="""
    rSlope := 0.0;                               // 斜率清零
    rIcpt := 0.0;                                // 截距清零
    rMaxRes := 0.0;                              // 残差清零
    bOk := FALSE;                                // 默认可解标志假
    IF rW1 <= 0.0 OR rW2 <= 0.0 OR rW3 <= 0.0 THEN  // 权重必须为正
        RETURN;                                  // 参数非法
    END_IF;
    rSw := rW1 + rW2 + rW3;                      // 权重和
    rSwx := rW1 * rX1 + rW2 * rX2 + rW3 * rX3;   // 加权 x 和
    rSwy := rW1 * rY1 + rW2 * rY2 + rW3 * rY3;   // 加权 y 和
    rSwxx := rW1 * rX1 * rX1 + rW2 * rX2 * rX2 + rW3 * rX3 * rX3;  // 加权 x 平方和
    rSwxy := rW1 * rX1 * rY1 + rW2 * rX2 * rY2 + rW3 * rX3 * rY3;  // 加权 xy 积和
    rDen := rSw * rSwxx - rSwx * rSwx;           // 法方程行列式
    IF rDen <= 0.0 THEN                          // 三点共线或权重退化
        RETURN;                                  // 斜面无解
    END_IF;
    rSlope := (rSw * rSwxy - rSwx * rSwy) / rDen;  // 加权最小二乘斜率
    rIcpt := (rSwy - rSlope * rSwx) / rSw;       // 截距由加权均值回代
    rE1 := ABS(rY1 - (rSlope * rX1 + rIcpt));    // 第 1 点残差
    rE2 := ABS(rY2 - (rSlope * rX2 + rIcpt));    // 第 2 点残差
    rE3 := ABS(rY3 - (rSlope * rX3 + rIcpt));    // 第 3 点残差
    rMaxRes := rE1;                              // 先取残差 1
    IF rE2 > rMaxRes THEN                        // 残差 2 更大
        rMaxRes := rE2;                          // 更新最大残差
    END_IF;
    IF rE3 > rMaxRes THEN                        // 残差 3 更大
        rMaxRes := rE3;                          // 更新最大残差
    END_IF;
    bOk := TRUE;                                 // 拟合可解
    {F} := rSlope;                               // 返回斜率
""",
    py="0.0 if (rW1<=0.0 or rW2<=0.0 or rW3<=0.0) else ((rW1+rW2+rW3)*(rW1*rX1*rY1+rW2*rX2*rY2+rW3*rX3*rY3)-(rW1*rX1+rW2*rX2+rW3*rX3)*(rW1*rY1+rW2*rY2+rW3*rY3))/((rW1+rW2+rW3)*(rW1*rX1*rX1+rW2*rX2*rX2+rW3*rX3*rX3)-(rW1*rX1+rW2*rX2+rW3*rX3)**2)",
    ret="REAL",
)

# ---- s04 CAN 位定时与采样点
FM.FAMS["s04"] = dict(
    ins=[('rFclk', 'REAL', 'CAN 控制器时钟 MHz'), ('rBaud', 'REAL', '目标波特率 kbit/s'),
         ('rTseg1', 'INT', 'TSEG1 段 tq 数'), ('rTseg2', 'INT', 'TSEG2 段 tq 数'),
         ('rSjw', 'INT', '同步跳转宽度 tq 数')],
    outs=[('rBt', 'INT', '每位 tq 总数'), ('rPresc', 'REAL', '位定时预分频'),
          ('rBaudAct', 'REAL', '实际波特率 kbit/s'), ('rSample', 'REAL', '采样点 %'), ('bOk', 'BOOL', '配置是否合法')],
    locs=[('rFrac', 'REAL', '预分频小数部分')],
    body="""
    rBt := 0;                                    // 位时间清零
    rPresc := 0.0;                               // 预分频清零
    rBaudAct := 0.0;                             // 实际波特率清零
    rSample := 0.0;                              // 采样点清零
    bOk := FALSE;                                // 默认不合法
    IF rFclk <= 0.0 OR rBaud <= 0.0 THEN         // 时钟或波特率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTseg1 < 1 OR rTseg2 < 1 THEN             // 段长不足
        RETURN;                                  // 参数非法
    END_IF;
    rBt := 1 + rTseg1 + rTseg2;                  // 同步段 + 传播段 + 相位段
    rPresc := rFclk * 1000000.0 / (rBaud * 1000.0 * INT_TO_REAL(rBt));  // 预分频
    rFrac := rPresc - TRUNC(rPresc);             // 小数部分
    rBaudAct := rFclk * 1000.0 / (rPresc * INT_TO_REAL(rBt));  // 实际波特率 kbit/s
    rSample := INT_TO_REAL(1 + rTseg1) / INT_TO_REAL(rBt) * 100.0;  // 采样点位置
    IF rFrac <= 0.01 THEN                        // 预分频可整除
        IF (rSample >= 75.0) AND (rSample <= 87.5) THEN  // 采样点规范带
            IF rSjw <= rTseg2 THEN               // SJW 不超相位段
                bOk := TRUE;                     // 配置合法
            END_IF;
        END_IF;
    END_IF;
    {F} := rPresc;                               // 返回预分频
""",
    py="0.0 if (rFclk<=0.0 or rBaud<=0.0 or rTseg1<1 or rTseg2<1) else rFclk*1000000.0/(rBaud*1000.0*(1+rTseg1+rTseg2))",
    ret="REAL",
)

# ---- s05 PROFIBUS DP 槽时间与总线循环时间
FM.FAMS["s05"] = dict(
    ins=[('rBaud', 'REAL', '波特率 kbit/s'), ('rSlaves', 'INT', '从站数量'),
         ('rBytes', 'INT', '每站交换字节数'), ('rTsdr', 'REAL', '从站响应时间（位时间倍数）')],
    outs=[('rTbit', 'REAL', '位时间 us'), ('rTsl', 'REAL', '槽时间 us'),
          ('rCycle', 'REAL', '总线循环时间 ms'), ('bOk', 'BOOL', '循环时间是否满足工艺')],
    locs=[],
    body="""
    rTbit := 0.0;                                // 位时间清零
    rTsl := 0.0;                                 // 槽时间清零
    rCycle := 0.0;                               // 循环时间清零
    bOk := FALSE;                                // 默认不满足
    IF rBaud <= 0.0 THEN                         // 波特率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSlaves < 1 OR rBytes < 1 THEN            // 从站或字节数不足
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsdr <= 0.0 THEN                         // 响应时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rTbit := 1000.0 / rBaud;                     // kbit/s → us
    rTsl := 300.0 * rTbit + rTsdr * rTbit;       // 规范 300 TBit + 从站响应
    rCycle := INT_TO_REAL(rSlaves) * (rTsl + INT_TO_REAL(rBytes) * 11.0 * rTbit) / 1000.0;  // 逐站累加折 ms
    IF rCycle <= 50.0 THEN                       // 常见过程控制可接受上限
        bOk := TRUE;                             // 满足
    END_IF;
    {F} := rCycle;                               // 返回循环时间
""",
    py="0.0 if (rBaud<=0.0 or rSlaves<1 or rBytes<1 or rTsdr<=0.0) else rSlaves*(300.0*(1000.0/rBaud)+rTsdr*(1000.0/rBaud)+rBytes*11.0*(1000.0/rBaud))/1000.0",
    ret="REAL",
)

# ---- s06 变频器直流母线纹波诊断
FM.FAMS["s06"] = dict(
    ins=[('rUmax', 'REAL', '母线电压周期最大值 V'), ('rUmin', 'REAL', '母线电压周期最小值 V'),
         ('rUavg', 'REAL', '母线平均电压 V'), ('rRipMax', 'REAL', '纹波率允许上限 %')],
    outs=[('rRipple', 'REAL', '纹波率 %'), ('rMargin', 'REAL', '裕度 %'), ('bOk', 'BOOL', '母线电容是否健康')],
    locs=[],
    body="""
    rRipple := 0.0;                              // 纹波率清零
    rMargin := 0.0;                              // 裕度清零
    bOk := FALSE;                                // 默认不健康
    IF rUavg <= 0.0 THEN                         // 平均值非正
        RETURN;                                  // 无法归一
    END_IF;
    IF rUmax <= rUmin THEN                       // 峰值不大于谷值
        RETURN;                                  // 采样或极性有误
    END_IF;
    IF rRipMax <= 0.0 THEN                       // 上限非正
        RETURN;                                  // 参数非法
    END_IF;
    rRipple := (rUmax - rUmin) / rUavg * 100.0;  // 峰峰值纹波率
    rMargin := rRipMax - rRipple;                // 距上限的裕度
    IF rMargin >= 0.0 THEN                       // 未超上限
        bOk := TRUE;                             // 电容容量未明显衰减
    END_IF;
    {F} := rRipple;                              // 返回纹波率
""",
    py="0.0 if (rUavg<=0.0 or rUmax<=rUmin or rRipMax<=0.0) else (rUmax-rUmin)/rUavg*100.0",
    ret="REAL",
)

ITEMS = [
    ("s01", "FC_DL_PredictorParamMismatchIdxCalc", "DL_Algo", "FUNCTION",
     "史密斯预估器三维参数失配指数：分别求增益、时间常数、纯滞后相对失配百分比，取绝对值等权平均得综合指数，"
     "超上限即判预估器需重新辨识，避免滞后补偿反向恶化回路。",
     ["控制", "史密斯预估", "失配", "滞后失配", "smith predictor", "mismatch"],
     dict(rKp=2.0, rT=30.0, rL=5.0, rKpm=2.2, rTm=33.0, rLm=5.5, rIdxMax=20.0)),
    ("s02", "FC_DL_ServoPulseEqFreqCalc", "DL_Motion", "FUNCTION",
     "电子齿轮脉冲当量与指令频率：脉冲当量=导程/(编码器分辨率×减速比)，再由目标进给速度求每秒脉冲数，"
     "折 kHz 后与控制器脉冲口上限比较，决定走脉冲口还是总线位置模式。",
     ["运动", "电子齿轮", "脉冲当量", "进给", "pulse", "gear ratio"],
     dict(rEnc=10000.0, rPitch=10.0, rRatio=1.0, rV=300.0)),
    ("s03", "FC_DL_WeightedLinearFitCalc", "DL_MathData", "FUNCTION",
     "三点加权最小二乘直线拟合：按加权法方程解斜率与截距，行列式非正即判三点共线或权重退化而拒算，"
     "并回代给出三点最大残差，用于传感器两点标定加一点的加权校准。",
     ["数学", "加权", "最小二乘", "拟合", "leastsquares", "regression"],
     dict(rX1=1.0, rY1=2.1, rW1=1.0, rX2=2.0, rY2=3.9, rW2=1.0, rX3=3.0, rY3=6.2, rW3=1.0)),
    ("s04", "FC_DL_Can_BitTimingSamplePointCalc", "DL_Comm", "FUNCTION",
     "CAN 位定时参数反算：位时间=1+TSEG1+TSEG2 个 tq，预分频=时钟/(波特率×位 tq 数)，"
     "再校验预分频可整除、采样点落在 75~87.5 %、SJW 不超 TSEG2，任一不满足即判该组寄存器配置不可用。",
     ["通信", "位定时", "采样点", "预分频", "baudrate", "tq"],
     dict(rFclk=40.0, rBaud=500.0, rTseg1=15, rTseg2=4, rSjw=3)),
    ("s05", "FC_DL_ProfibusDpSerialSlotTimeCalc", "DL_Comm", "FUNCTION",
     "PROFIBUS DP 槽时间与总线循环时间：位时间=1000/波特率(us)，槽时间按规范 300 位时间加从站响应，"
     "逐站累加报文长度并按 11 位/字节折出循环时间，超 50 ms 即判不满足过程控制扫描周期。",
     ["通信", "槽时间", "循环时间", "profibus", "serial", "response"],
     dict(rBaud=500.0, rSlaves=20, rBytes=10, rTsdr=11.0)),
    ("s06", "FC_DL_DiagDcBusRippleChk", "DL_Diag", "FUNCTION",
     "变频器直流母线纹波诊断：按周期峰峰值与平均值之比求纹波率，与允许上限比较得裕度，"
     "裕度为负即判母线电容容量衰减或整流侧缺相，用于预防直流欠压跳机。",
     ["诊断", "母线", "纹波", "电容衰减", "dcbus", "ripple"],
     dict(rUmax=620.0, rUmin=540.0, rUavg=580.0, rRipMax=10.0)),
]
