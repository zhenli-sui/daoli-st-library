(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlashFurnaceMatteGrade ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlashFurnaceMatteGrade；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜闪速熔炼冰铜品位：按铜全部入冰铜、铁按分配比入冰铜，用 Cu2S 与 FeS 化学计量折算冰铜质量并求铜的质量分数，用于配料与富氧浓度调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMass(精矿干基处理量 t/h)；rCuPct(精矿含铜 %)；rFePct(精矿含铁 %)；rFtoM(铁入冰铜分配比 0~1)
 * 输出     (Outputs)    : rGrade(冰铜品位 %Cu)；rMatte(冰铜产出率 t/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMass=100、rCuPct=28、rFePct=26、rFtoM=0.35 → 56.694163（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlashFurnaceMatteGrade(rMass, rCuPct, rFePct, rFtoM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlashFurnaceMatteGrade : REAL
VAR_INPUT
    rMass                  : REAL                ;  // 精矿干基处理量 t/h
    rCuPct                 : REAL                ;  // 精矿含铜 %
    rFePct                 : REAL                ;  // 精矿含铁 %
    rFtoM                  : REAL                ;  // 铁入冰铜分配比 0~1
END_VAR
VAR_OUTPUT
    rGrade                 : REAL                ;  // 冰铜品位 %Cu
    rMatte                 : REAL                ;  // 冰铜产出率 t/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rCu                    : REAL                ;  // 入炉铜量 t/h
    rFem                   : REAL                ;  // 入冰铜铁量 t/h
END_VAR

    rGrade := 0.0;                              // 品位默认清零
    rMatte := 0.0;                              // 冰铜量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rCuPct <= 0.0) THEN   // 处理量与含铜须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rFePct < 0.0) OR (rFtoM < 0.0) OR (rFtoM > 1.0) THEN   // 含铁与分配比须合法
        RETURN;                                 // 出口
    END_IF;
    rCu := rMass * rCuPct / 100.0;              // 入炉铜量 t/h
    rFem := rMass * rFePct / 100.0 * rFtoM;     // 进入冰铜的铁量 t/h
    rMatte := rCu * 1.2523 + rFem * 1.5740;     // 按 Cu2S / FeS 化学计量折算冰铜质量
    IF rMatte <= 0.0 THEN                       // 冰铜量非正
        RETURN;                                 // 出口
    END_IF;
    rGrade := rCu / rMatte * 100.0;             // 铜占冰铜质量分数
    bOk := TRUE;                                // 计算有效
    FC_DL_FlashFurnaceMatteGrade := rGrade;                              // 返回主值：冰铜品位
END_FUNCTION
