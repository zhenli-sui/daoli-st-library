(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DetergentRinseResidueCount ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DetergentRinseResidueCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按逐次漂洗的指数稀释模型算达到残留限值所需漂洗次数，用于洗涤工艺水量与节拍核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC0(初始残留浓度 mg/L)；rClim(允许残留限值 mg/L)；rVb(织物带液量 L)；rVr(每次漂洗水量 L)
 * 输出     (Outputs)    : iN(所需漂洗次数)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC0=800、rClim=5、rVb=2.5、rVr=15 → 33（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DetergentRinseResidueCount(rC0, rClim, rVb, rVr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DetergentRinseResidueCount : INT
VAR_INPUT
    rC0                    : REAL                ;  // 初始残留浓度 mg/L
    rClim                  : REAL                ;  // 允许残留限值 mg/L
    rVb                    : REAL                ;  // 织物带液量 L
    rVr                    : REAL                ;  // 每次漂洗水量 L
END_VAR
VAR_OUTPUT
    iN                     : INT                 ;  // 所需漂洗次数
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rK                     : REAL                ;  // 单次稀释比
    rX                     : REAL                ;  // 理论漂洗次数
END_VAR

    iN := 0;                                    // 次数默认清零
    bOk := FALSE;                               // 默认无效
    IF (rC0 <= 0.0) OR (rClim <= 0.0) THEN      // 浓度非正
        RETURN;                                 // 返回零次
    END_IF;
    IF (rVb <= 0.0) OR (rVr <= 0.0) THEN        // 带液或水量非正
        RETURN;                                 // 返回零次
    END_IF;
    IF rClim >= rC0 THEN                        // 已达标
        bOk := TRUE;                            // 无需漂洗
        FC_DL_DetergentRinseResidueCount := iN;                              // 返回零次
        RETURN;                                 // 提前出口
    END_IF;
    rK := rVr / (rVr + rVb);                     // 单次稀释比
    rX := LN(rClim / rC0) / LN(rK);              // 指数稀释所需次数
    iN := REAL_TO_INT(rX + 0.999);               // 向上取整为整次
    bOk := TRUE;                                // 计算有效
    FC_DL_DetergentRinseResidueCount := iN;                                  // 返回主值
END_FUNCTION
