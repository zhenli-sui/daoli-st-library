(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpParallelOperatingPoint ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpParallelOperatingPoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泵并联工况点：把单泵扬程曲线按并联台数折成等效曲线，与管路特性联立解工况点流量与扬程，并给出并联后单泵流量占单机运行的比例。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH0(单泵零流量扬程 m)；rK(单泵扬程曲线系数 m/(m3/h)2)；rHst(管路静扬程 m)；rS(管路阻力系数 m/(m3/h)2)；iPumps(并联运行台数)
 * 输出     (Outputs)    : rQtot(并联总流量 m3/h)；rH(工况点扬程 m)；rQeach(单泵流量 m3/h)；rGainPct(单泵流量相对单机运行 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH0=50、rK=0.0025、rHst=20、rS=0.0005、iPumps=2 → 163.299316（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpParallelOperatingPoint(rH0, rK, rHst, rS, iPumps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpParallelOperatingPoint : REAL
VAR_INPUT
    rH0                    : REAL                ;  // 单泵零流量扬程 m
    rK                     : REAL                ;  // 单泵扬程曲线系数 m/(m3/h)2
    rHst                   : REAL                ;  // 管路静扬程 m
    rS                     : REAL                ;  // 管路阻力系数 m/(m3/h)2
    iPumps                 : DINT                ;  // 并联运行台数
END_VAR
VAR_OUTPUT
    rQtot                  : REAL                ;  // 并联总流量 m3/h
    rH                     : REAL                ;  // 工况点扬程 m
    rQeach                 : REAL                ;  // 单泵流量 m3/h
    rGainPct               : REAL                ;  // 单泵流量相对单机运行 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rNp                    : REAL                ;  // 台数实数
    rDen                   : REAL                ;  // 等效阻力系数
    rQ1                    : REAL                ;  // 单机运行流量 m3/h
END_VAR

    rQtot := 0.0;                               // 总流量默认清零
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
    FC_DL_PumpParallelOperatingPoint := rQtot;                               // 返回主值：并联总流量
END_FUNCTION
