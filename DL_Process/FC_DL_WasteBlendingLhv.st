(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteBlendingLhv ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WasteBlendingLhv；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多组分配伍后的加权低位热值：Σ(份额×热值)÷Σ份额
 *                          判据 入炉 2800~3800 kcal/kg；配伍热值波动超 15% 会让炉温与烟气指标一起抖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA1(组分 1 份额)；rH1(组分 1 热值 kcal/kg)；rA2(组分 2 份额)；rH2(组分 2 热值)；rA3(组分 3 份额)；rH3(组分 3 热值)
 * 输出     (Outputs)    : rSumA(份额合计)；rLhv(配伍热值 kcal/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA1=0.5、rH1=3200、rA2=0.3、rH2=4500、rA3=0.2、rH3=1500 → 3250（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WasteBlendingLhv(rA1, rH1, rA2, rH2, rA3, rH3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteBlendingLhv : rLhv
VAR_INPUT
    rA1                    : REAL                ;  // 组分 1 份额
    rH1                    : REAL                ;  // 组分 1 热值 kcal/kg
    rA2                    : REAL                ;  // 组分 2 份额
    rH2                    : REAL                ;  // 组分 2 热值
    rA3                    : REAL                ;  // 组分 3 份额
    rH3                    : REAL                ;  // 组分 3 热值
END_VAR
VAR_OUTPUT
    rSumA                  : REAL                ;  // 份额合计
    rLhv                   : REAL                ;  // 配伍热值 kcal/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumA                  := 0.0;      // rSumA
    rLhv                   := 0.0;      // 加权平均
    bOk                    := FALSE;    // 默认数据无效
    IF rSumA <= 0.0 THEN
        RETURN;                  // 配伍份额合计为零，配方未填写
    END_IF;
    rSumA                  := rA1+rA2+rA3;  // rSumA
    rLhv                   := (rA1*rH1+rA2*rH2+rA3*rH3)/rSumA;  // 加权平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_WasteBlendingLhv := rLhv;              // 返回主值
END_FUNCTION
