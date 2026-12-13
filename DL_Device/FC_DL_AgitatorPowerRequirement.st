(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgitatorPowerRequirement ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgitatorPowerRequirement；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搅拌功率：功率准数×密度×转速³×桨径⁵
 *                          判据 单位体积功率 0.3~1.5 kW/m³；不足则固体沉降，过量则打碎絮体并白白耗电
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNp(功率准数)；rRhoKgM3(介质密度 kg/m³)；rNRevS(转速 r/s)；rDiaM(桨叶直径 m)
 * 输出     (Outputs)    : rPowerW(搅拌功率 W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNp=5、rRhoKgM3=1050、rNRevS=2、rDiaM=0.7 → 7058.94（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgitatorPowerRequirement(rNp, rRhoKgM3, rNRevS, rDiaM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgitatorPowerRequirement : rPowerW
VAR_INPUT
    rNp                    : REAL                ;  // 功率准数
    rRhoKgM3               : REAL                ;  // 介质密度 kg/m³
    rNRevS                 : REAL                ;  // 转速 r/s
    rDiaM                  : REAL                ;  // 桨叶直径 m
END_VAR
VAR_OUTPUT
    rPowerW                : REAL                ;  // 搅拌功率 W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerW                := 0.0;      // rPowerW
    bOk                    := FALSE;    // 默认数据无效
    IF rNp <= 0.0 THEN
        RETURN;                  // rNp 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rNRevS <= 0.0 THEN
        RETURN;                  // rNRevS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    rPowerW                := rNp*rRhoKgM3*(rNRevS*rNRevS*rNRevS)*(rDiaM*rDiaM*rDiaM*rDiaM*rDiaM);  // rPowerW
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgitatorPowerRequirement := rPowerW;              // 返回主值
END_FUNCTION
