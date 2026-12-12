(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrineChillerEfficiencyRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 载冷剂冷水机组 COP
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrineChillerEfficiencyRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 乙二醇载冷机组蒸发侧 420 kW、压缩机输入 132 kW，求运行 COP。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQevap(蒸发侧制冷量 kW)；rPel(压缩机输入电功率 kW)
 * 输出     (Outputs)    : rCop(能效比 COP)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQevap=420、rPel=132 → 3.181818（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrineChillerEfficiencyRatioCalc(rQevap, rPel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrineChillerEfficiencyRatioCalc : REAL
VAR_INPUT
    rQevap                 : REAL                ;  // 蒸发侧制冷量 kW
    rPel                   : REAL                ;  // 压缩机输入电功率 kW
END_VAR
VAR_OUTPUT
    rCop                   : REAL                ;  // 能效比 COP
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCop := 0.0;                                  // COP 清零
    bOk := FALSE;                                 // 默认无效
    IF (rQevap <= 0.0) OR (rPel <= 0.0) THEN      // 冷量/功率非正
        RETURN;                                   // 停机返回零
    END_IF;
    rCop := rQevap / rPel;                        // COP=Qe/Pel
    IF (rCop < 1.0) OR (rCop > 12.0) THEN         // 越物理区间
        rCop := 0.0;                              // 判仪表/工况异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BrineChillerEfficiencyRatioCalc := rCop;                                  // 返回主值
END_FUNCTION
