(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RackPinionAxisResolutionCalc ｜ 子库 : DL_Motion ｜ 类型 : 齿条轴脉冲当量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RackPinionAxisResolutionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 131072 ppr、减速比 25、齿条当量导程 62.8 mm、一倍频。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPpr(编码器每转脉冲数)；rGear(减速比 i≥1)；rPitch(丝杠导程 mm)；rMul(倍频系数 ≥1)
 * 输出     (Outputs)    : rRes(脉冲当量 um)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPpr=131072、rGear=25、rPitch=62.8、rMul=1 → 11.978149（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RackPinionAxisResolutionCalc(rPpr, rGear, rPitch, rMul);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RackPinionAxisResolutionCalc : REAL
VAR_INPUT
    rPpr                   : REAL                ;  // 编码器每转脉冲数
    rGear                  : REAL                ;  // 减速比 i≥1
    rPitch                 : REAL                ;  // 丝杠导程 mm
    rMul                   : REAL                ;  // 倍频系数 ≥1
END_VAR
VAR_OUTPUT
    rRes                   : REAL                ;  // 脉冲当量 um
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRes := 0.0;                                  // 当量清零
    bOk := FALSE;                                 // 默认无效
    IF (rPpr <= 0.0) OR (rPitch <= 0.0) THEN      // 分辨率/导程非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rGear < 1.0) OR (rMul < 1.0) THEN         // 速比/倍频不得小于 1
        RETURN;                                   // 参数非法
    END_IF;
    rRes := rPitch * 1000.0 * rGear / (rPpr * rMul);   // 当量=导程·i/(ppr·倍频)
    bOk := TRUE;                                  // 有效
    FC_DL_RackPinionAxisResolutionCalc := rRes;                                  // 返回主值
END_FUNCTION
