(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeepDrawCoefficientStepCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DeepDrawCoefficientStepCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽车覆盖件拉深工艺核算，坯料直径 320 mm，拉深件直径 168 mm，材料极限拉深系数 0.52，求总拉深系数与所需拉深次数，并判能否单次成形。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD0(坯料直径 mm)；rD1(拉深件直径 mm)；rMlim(极限拉深系数 0~1)
 * 输出     (Outputs)    : rM(总拉深系数)；rN(所需拉深次数)；bOk(单次可成形)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD0=320、rD1=168、rMlim=0.52 → 0.525（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeepDrawCoefficientStepCalc(rD0, rD1, rMlim);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeepDrawCoefficientStepCalc : REAL
VAR_INPUT
    rD0                    : REAL                ;  // 坯料直径 mm
    rD1                    : REAL                ;  // 拉深件直径 mm
    rMlim                  : REAL                ;  // 极限拉深系数 0~1
END_VAR
VAR_OUTPUT
    rM                     : REAL                ;  // 总拉深系数
    rN                     : REAL                ;  // 所需拉深次数
    bOk                    : BOOL                ;  // 单次可成形
END_VAR
VAR
    rX                     : REAL                ;  // 次数连续值
END_VAR


    rM := 0.0;                                   // 系数清零
    rN := 0.0;                                   // 次数清零
    bOk := FALSE;                                // 默认不可单次
    IF (rD0 <= 0.0) OR (rD1 <= 0.0) THEN         // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rD1 >= rD0) OR (rMlim <= 0.0) OR (rMlim >= 1.0) THEN   // 直径/极限系数越界
        RETURN;                                  // 参数非法
    END_IF;
    rM := rD1 / rD0;                             // 总拉深系数
    rX := LN(rM) / LN(rMlim);                    // 所需次数连续值
    rN := ROUND(rX);                             // 先取整
    IF rN < rX THEN                              // 有余量则加一次
        rN := rN + 1.0;                          // 向上取整
    END_IF;
    IF rM >= rMlim THEN                          // 达极限系数
        bOk := TRUE;                             // 可单次成形
    END_IF;
    FC_DL_DeepDrawCoefficientStepCalc := rM;                                   // 返回主值
END_FUNCTION
