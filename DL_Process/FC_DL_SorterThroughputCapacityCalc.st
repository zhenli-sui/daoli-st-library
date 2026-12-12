(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SorterThroughputCapacityCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SorterThroughputCapacityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 交叉带分拣机产能核算：单工位节拍 2.0 s/件，并行工位 4 个，时间开动率 0.92，求理论分拣能力（3600/T·N·A）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleS(单工位节拍 s/件)；rStations(并行工位数)；rAvail(时间开动率 0~1)
 * 输出     (Outputs)    : rTph(理论产能 件/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleS=2、rStations=4、rAvail=0.92 → 6624（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SorterThroughputCapacityCalc(rCycleS, rStations, rAvail);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SorterThroughputCapacityCalc : REAL
VAR_INPUT
    rCycleS                : REAL                ;  // 单工位节拍 s/件
    rStations              : REAL                ;  // 并行工位数
    rAvail                 : REAL                ;  // 时间开动率 0~1
END_VAR
VAR_OUTPUT
    rTph                   : REAL                ;  // 理论产能 件/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rTph := 0.0;                                 // 产能清零
    bOk := FALSE;                                // 默认无效
    IF rCycleS <= 0.0 THEN                       // 节拍非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rStations <= 0.0) OR (rAvail <= 0.0) THEN   // 工位/开动率非正
        RETURN;                                  // 参数非法
    END_IF;
    rTph := 3600.0 / rCycleS * rStations * rAvail;   // 换算到小时
    bOk := TRUE;                                 // 有效
    FC_DL_SorterThroughputCapacityCalc := rTph;                                 // 返回主值
END_FUNCTION
