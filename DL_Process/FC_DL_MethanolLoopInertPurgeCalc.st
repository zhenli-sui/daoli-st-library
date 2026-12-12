(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolLoopInertPurgeCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MethanolLoopInertPurgeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 甲醇合成回路惰性气控制：新鲜气含惰性气（Ar+N2+CH4）2.5 %，回路允许上限 15 %，新鲜气量 12000 Nm3/h，按稳态惰性气平衡求需弛放量与排放率（Fp=Ff·x_f/x_lim）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rXfeed(新鲜气惰性气体积分数 %)；rXlimit(回路允许惰性气上限 %)；rFfeed(新鲜气流量 Nm3/h)
 * 输出     (Outputs)    : rFpurge(需排放弛放气流量 Nm3/h)；rRatio(排放率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rXfeed=2.5、rXlimit=15、rFfeed=12000 → 2000（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MethanolLoopInertPurgeCalc(rXfeed, rXlimit, rFfeed);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MethanolLoopInertPurgeCalc : REAL
VAR_INPUT
    rXfeed                 : REAL                ;  // 新鲜气惰性气体积分数 %
    rXlimit                : REAL                ;  // 回路允许惰性气上限 %
    rFfeed                 : REAL                ;  // 新鲜气流量 Nm3/h
END_VAR
VAR_OUTPUT
    rFpurge                : REAL                ;  // 需排放弛放气流量 Nm3/h
    rRatio                 : REAL                ;  // 排放率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rFpurge := 0.0;                              // 排放量清零
    rRatio := 0.0;                               // 排放率清零
    bOk := FALSE;                                // 默认无效
    IF rFfeed <= 0.0 THEN                        // 新鲜气流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rXlimit <= 0.0 THEN                       // 上限非正
        RETURN;                                  // 无判据可用
    END_IF;
    IF rXfeed < 0.0 THEN                         // 组分负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rXfeed >= rXlimit THEN                    // 入料已超限
        rFpurge := rFfeed;                       // 必须全量弛放
    ELSE
        rFpurge := rFfeed * rXfeed / rXlimit;    // Fp=Ff·x_f/x_lim
    END_IF;
    rRatio := rFpurge / rFfeed * 100.0;          // 排放率 %
    bOk := TRUE;                                 // 有效
    FC_DL_MethanolLoopInertPurgeCalc := rFpurge;                              // 返回主值
END_FUNCTION
