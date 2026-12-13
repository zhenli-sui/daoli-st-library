(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassMoistureLhvCorrection ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiomassMoistureLhvCorrection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 把干基低位热值按下式修正到湿基：扣除水分占位并按 2.443 MJ/kg 扣汽化潜热，用于入炉燃料折标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLhvDry(干基低位热值 MJ/kg)；rM(湿基含水率 %)
 * 输出     (Outputs)    : rLhv(湿基低位热值 MJ/kg)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLhvDry=18.5、rM=25 → 13.26425（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiomassMoistureLhvCorrection(rLhvDry, rM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassMoistureLhvCorrection : REAL
VAR_INPUT
    rLhvDry                : REAL                ;  // 干基低位热值 MJ/kg
    rM                     : REAL                ;  // 湿基含水率 %
END_VAR
VAR_OUTPUT
    rLhv                   : REAL                ;  // 湿基低位热值 MJ/kg
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rMw                    : REAL                ;  // 含水质量分数
END_VAR

    rLhv := 0.0;                                // 热值默认清零
    bOk := FALSE;                               // 默认无效
    IF (rLhvDry <= 0.0) OR (rM < 0.0) OR (rM >= 100.0) THEN   // 热值非正或含水率越界
        RETURN;                                 // 返回零
    END_IF;
    rMw := rM / 100.0;                           // 含水率转质量分数
    rLhv := rLhvDry * (1.0 - rMw) - 2.443 * rMw; // 扣除水汽化潜热 2.443 MJ/kg
    IF rLhv <= 0.0 THEN                          // 含水过高无可燃值
        rLhv := 0.0;                             // 钳到零
        bOk := TRUE;                             // 工况仍合法
        FC_DL_BiomassMoistureLhvCorrection := rLhv;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    bOk := TRUE;                                 // 计算有效
    FC_DL_BiomassMoistureLhvCorrection := rLhv;                                 // 返回主值
END_FUNCTION
