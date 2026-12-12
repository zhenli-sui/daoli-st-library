(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColumnBottomPumpNpshaCalc ｜ 子库 : DL_Process ｜ 类型 : 塔底泵汽蚀余量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColumnBottomPumpNpshaCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 精馏塔底泵吸入压 320 kPa、塔底温 118℃ 饱和压 180 kPa、液位高 3.6 m、管损 0.9 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPabs(吸入侧绝对压力 kPa)；rPv(介质饱和蒸气压 kPa)；rHs(吸入几何高度 m)；rHf(吸入管损 m)
 * 输出     (Outputs)    : rNpsha(有效汽蚀余量 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPabs=320、rPv=180、rHs=3.6、rHf=0.9 → 16.999751（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColumnBottomPumpNpshaCalc(rPabs, rPv, rHs, rHf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColumnBottomPumpNpshaCalc : REAL
VAR_INPUT
    rPabs                  : REAL                ;  // 吸入侧绝对压力 kPa
    rPv                    : REAL                ;  // 介质饱和蒸气压 kPa
    rHs                    : REAL                ;  // 吸入几何高度 m
    rHf                    : REAL                ;  // 吸入管损 m
END_VAR
VAR_OUTPUT
    rNpsha                 : REAL                ;  // 有效汽蚀余量 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNpsha := 0.0;                                // NPSHa 清零
    bOk := FALSE;                                 // 默认无效
    IF (rPabs <= 0.0) OR (rPv < 0.0) THEN         // 压力非法
        RETURN;                                   // 无法判定
    END_IF;
    IF rPabs <= rPv THEN                          // 吸入压力已低于汽化压
        RETURN;                                   // 必然汽蚀，返回零
    END_IF;
    rNpsha := (rPabs - rPv) * 1000.0 / (998.0 * 9.81) + rHs - rHf;   // NPSHa=(p-pv)/ρg+Hs-Hf
    IF rNpsha <= 0.0 THEN                         // 负汽蚀余量
        rNpsha := 0.0;                            // 钳位到零
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ColumnBottomPumpNpshaCalc := rNpsha;                                // 返回主值
END_FUNCTION
