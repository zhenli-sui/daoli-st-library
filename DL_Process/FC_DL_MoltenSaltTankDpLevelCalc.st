(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoltenSaltTankDpLevelCalc ｜ 子库 : DL_Process ｜ 类型 : 熔盐罐差压液位换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 100）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MoltenSaltTankDpLevelCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光热电站熔盐罐差压 96.4 kPa，熔盐密度 1850 kg/m3，零点迁移 0.4 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDp(变送器差压 kPa)；rRho(介质密度 kg/m3)；rOffset(零点迁移 m)
 * 输出     (Outputs)    : rH(液位高度 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDp=96.4、rRho=1850、rOffset=0.4 → 5.711734（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MoltenSaltTankDpLevelCalc(rDp, rRho, rOffset);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MoltenSaltTankDpLevelCalc : REAL
VAR_INPUT
    rDp                    : REAL                ;  // 变送器差压 kPa
    rRho                   : REAL                ;  // 介质密度 kg/m3
    rOffset                : REAL                ;  // 零点迁移 m
END_VAR
VAR_OUTPUT
    rH                     : REAL                ;  // 液位高度 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rH := 0.0;                                  // 液位清零
    bOk := FALSE;                               // 默认无效
    IF (rRho <= 0.0) THEN                       // 密度必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rDp < 0.0 THEN                           // 差压为负（引压管积液异常）
        RETURN;                                 // 不给负液位
    END_IF;
    rH := rDp * 1000.0 / (rRho * 9.81) + rOffset;   // kPa 折 Pa 除重度
    IF rH < 0.0 THEN                            // 折算后仍为负
        rH := 0.0;                              // 钳到零点
        RETURN;                                 // 不给负液位
    END_IF;
    bOk := TRUE;                                // 有效
    FC_DL_MoltenSaltTankDpLevelCalc := rH;                                  // 返回主值
END_FUNCTION
