# -*- coding: utf-8 -*-
"""R196 D 路径批（AUTHOR 主创 6 件，origin=original-author）。族见 _r196_fam.py。

选题按缺口优先：控制律实现细节（B3）、诊断与安全（B5）、实时数据结构（B1）。
"""
import _r196_fam  # noqa: F401  注册族

ITEMS = [
    ("d01", "FC_DL_CtrlRateLimiterLag", "DL_Control", "FC",
     "执行器速率限制的到达时间与等效滞后：由当前输出与目标给定之差除以允许变化率得到达时间，折算扫描周期数与等效相位滞后，用于调节阀动作时间预算与回路整定前评估。",
     ["速率限制", "变化率", "到达时间", "执行器", "限幅"],
     dict(rSp=100.0, rOut=0.0, rRate=5.0, rPeriod=100.0)),

    ("d02", "FC_DL_CtrlIntegralSaturationExit", "DL_Control", "FC",
     "积分饱和退饱和时间：限幅造成的输出超出量除以积分项回落速率（Kp×偏差/积分时间）得退饱和所需时间与周期数，用于抗饱和策略效果评估与回路切换预判。",
     ["积分饱和", "退饱和", "恢复时间", "限幅", "PID"],
     dict(rExcess=40.0, rKp=2.0, rTi=60.0, rE=5.0, rPeriod=100.0)),

    ("d03", "FC_DL_InterlockBypassTimer", "DL_Diag", "FC",
     "互锁旁路累计时长超时判定：按累计旁路时长与允许总时长额度给出剩余额度、已用比例与耗尽标志，支持复位，用于检修旁路的时限管理与审计留痕。",
     ["互锁", "旁路", "超时", "计时", "安全"],
     dict(rLimit=600.0, rAcc=540.0, rAdd=0.1, bReset=False)),

    ("d04", "FC_DL_ScanCycleOverrunStat", "DL_Control", "FC",
     "扫描周期超时与负荷统计：由周期总数、超周期次数、平均与最长扫描时间给出超周期率、平均负荷率与最坏抖动倍数，并按负荷与抖动双条件判实时风险。",
     ["扫描周期", "超时", "抖动", "CPU负荷", "实时"],
     dict(iCycles=10000, iOver=37, rAvg=82.5, rSet=100.0, rWorst=245.0)),

    ("d05", "FC_DL_TaskPriorityInvBound", "DL_Control", "FC",
     "优先级反转阻塞时间上界：按可抢占的低优先级任务数与最长共享临界区长度给出阻塞上界，加上自身最坏执行时间得时限占用率与可调度判定，用于实时任务集设计校核。",
     ["优先级反转", "阻塞时间", "实时调度", "临界区", "时限"],
     dict(iLower=3, rCs=200.0, rWcet=300.0, rDeadline=2.0)),

    ("d06", "FC_DL_AlarmChatterCount", "DL_Diag", "FC",
     "报警抖动计数与去抖延时：由观察窗内变位次数算变位率，按两倍平均变位间隔给出去抖延时建议，并以允许变位率判定抖动报警，用于报警泛滥治理与死区整定。",
     ["报警", "抖动", "颤振", "计数", "去抖"],
     dict(iTrans=40, rWin=600.0, rMaxRate=3.0)),
]
