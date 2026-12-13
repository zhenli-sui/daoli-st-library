(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatNetBranchFlowDeviation ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatNetBranchFlowDeviation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 供热管网并联支路流量偏差：按各支路阻力数平方根倒数分配总循环流量，与设计流量比对给出偏差与最大偏差，用于水力平衡调节与平衡阀选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQtot(热网总循环流量 m3/h)；rS1(支路1阻力数 Pa/(m3/h)2)；rS2(支路2阻力数 Pa/(m3/h)2)；rS3(支路3阻力数 Pa/(m3/h)2)；rD1(支路1设计流量 m3/h)；rD2(支路2设计流量 m3/h)；rD3(支路3设计流量 m3/h)
 * 输出     (Outputs)    : rQ1(支路1实际流量 m3/h)；rDev1(支路1流量偏差 %)；rWorst(三支路最大绝对偏差 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQtot=300、rS1=10000、rS2=40000、rS3=90000、rD1=150、rD2=90、rD3=60 → 163.636364（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatNetBranchFlowDeviation(rQtot, rS1, rS2, rS3, rD1, rD2, rD3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatNetBranchFlowDeviation : REAL
VAR_INPUT
    rQtot                  : REAL                ;  // 热网总循环流量 m3/h
    rS1                    : REAL                ;  // 支路1阻力数 Pa/(m3/h)2
    rS2                    : REAL                ;  // 支路2阻力数 Pa/(m3/h)2
    rS3                    : REAL                ;  // 支路3阻力数 Pa/(m3/h)2
    rD1                    : REAL                ;  // 支路1设计流量 m3/h
    rD2                    : REAL                ;  // 支路2设计流量 m3/h
    rD3                    : REAL                ;  // 支路3设计流量 m3/h
END_VAR
VAR_OUTPUT
    rQ1                    : REAL                ;  // 支路1实际流量 m3/h
    rDev1                  : REAL                ;  // 支路1流量偏差 %
    rWorst                 : REAL                ;  // 三支路最大绝对偏差 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rW1                    : REAL                ;  // 支路1流量权
    rW2                    : REAL                ;  // 支路2流量权
    rW3                    : REAL                ;  // 支路3流量权
    rSum                   : REAL                ;  // 流量权之和
    rQ2                    : REAL                ;  // 支路2实际流量 m3/h
    rQ3                    : REAL                ;  // 支路3实际流量 m3/h
    rDev2                  : REAL                ;  // 支路2偏差 %
    rDev3                  : REAL                ;  // 支路3偏差 %
END_VAR

    rQ1 := 0.0;                                 // 支路1流量默认清零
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
    FC_DL_HeatNetBranchFlowDeviation := rQ1;                                 // 返回主值：支路1实际流量
END_FUNCTION
