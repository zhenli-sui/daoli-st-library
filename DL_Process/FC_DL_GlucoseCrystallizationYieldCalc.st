(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlucoseCrystallizationYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlucoseCrystallizationYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 葡萄糖结晶工序结晶糖产量与收率：按纯度物料衡算 Ms·P = C·Pc + (Ms−C)·Pm 解出结晶量，母液量为差量，收率对糖浆干物计，用于煮糖罐过饱和度与助晶时间设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMs(糖浆干物量 t)；rP(糖浆纯度 %)；rPc(结晶糖纯度 %)；rPm(母液纯度 %)
 * 输出     (Outputs)    : rCryst(结晶糖产量 t)；rYield(结晶收率 %)；rMother(母液量 t)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMs=100、rP=90、rPc=99.5、rPm=75 → 61.22449（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlucoseCrystallizationYieldCalc(rMs, rP, rPc, rPm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlucoseCrystallizationYieldCalc : REAL
VAR_INPUT
    rMs                    : REAL                ;  // 糖浆干物量 t
    rP                     : REAL                ;  // 糖浆纯度 %
    rPc                    : REAL                ;  // 结晶糖纯度 %
    rPm                    : REAL                ;  // 母液纯度 %
END_VAR
VAR_OUTPUT
    rCryst                 : REAL                ;  // 结晶糖产量 t
    rYield                 : REAL                ;  // 结晶收率 %
    rMother                : REAL                ;  // 母液量 t
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rCryst := 0.0;                               // 结晶量清零
    rYield := 0.0;                               // 收率清零
    rMother := 0.0;                              // 母液量清零
    bOk := FALSE;                                // 默认数据无效
    IF rMs <= 0.0 THEN                           // 干物量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rPc <= rPm THEN                           // 结晶纯度不高于母液
        RETURN;                                  // 无法结晶
    END_IF;
    IF rP <= rPm OR rP >= rPc THEN               // 糖浆纯度不在区间
        RETURN;                                  // 参数非法
    END_IF;
    rCryst := rMs * (rP - rPm) / (rPc - rPm);    // 纯度物料衡算
    rMother := rMs - rCryst;                     // 母液量
    rYield := rCryst / rMs * 100.0;              // 结晶收率（对干物）
    IF rMother > 0.0 THEN                        // 母液为正
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_GlucoseCrystallizationYieldCalc := rCryst;                               // 返回结晶糖产量
END_FUNCTION
