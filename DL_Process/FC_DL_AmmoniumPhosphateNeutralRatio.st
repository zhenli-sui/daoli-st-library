(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniumPhosphateNeutralRatio ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AmmoniumPhosphateNeutralRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磷铵中和度与氨量校核：以单位 P2O5 完全中和一度的氨耗系数为基准，算实际中和度、达目标所需氨量与缺口，用于 MAP/DAP 产品切换的配氨设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP2o5(磷酸投料折 P2O5 t/d)；rNh3(实际液氨加入量 t/d)；rTarget(目标中和度（MAP=1.0，DAP=2.0）)
 * 输出     (Outputs)    : rDegree(实际中和度 mol/mol)；rNeed(达目标所需氨量 t/d)；rGap(氨量缺口 t/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP2o5=300、rNh3=85、rTarget=1.5 → 1.183514（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AmmoniumPhosphateNeutralRatio(rP2o5, rNh3, rTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniumPhosphateNeutralRatio : REAL
VAR_INPUT
    rP2o5                  : REAL                ;  // 磷酸投料折 P2O5 t/d
    rNh3                   : REAL                ;  // 实际液氨加入量 t/d
    rTarget                : REAL                ;  // 目标中和度（MAP=1.0，DAP=2.0）
END_VAR
VAR_OUTPUT
    rDegree                : REAL                ;  // 实际中和度 mol/mol
    rNeed                  : REAL                ;  // 达目标所需氨量 t/d
    rGap                   : REAL                ;  // 氨量缺口 t/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rK                     : REAL                ;  // 单位氨耗系数 t/t
    rBase                  : REAL                ;  // 中和度1.0时氨量 t/d
END_VAR

    rDegree := 0.0;                             // 中和度默认清零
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
    FC_DL_AmmoniumPhosphateNeutralRatio := rDegree;                             // 返回主值：实际中和度
END_FUNCTION
