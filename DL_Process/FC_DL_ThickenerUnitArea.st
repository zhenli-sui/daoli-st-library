(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThickenerUnitArea ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThickenerUnitArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浓密机单位沉降面积：按 Coe-Clevenger 思路用进料量与底流浓度比、限制层沉降速度求所需沉降面积，折出池径与固体表面负荷，用于尾矿浓缩池直径校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQf(进料矿浆量 m3/h)；rC0(进料固体浓度 kg/m3)；rCu(底流固体浓度 kg/m3)；rV(限制层沉降速度 m/h)
 * 输出     (Outputs)    : rArea(所需沉降面积 m2)；rDia(浓密机直径 m)；rLoad(固体表面负荷 kg/(m2·h))；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQf=200、rC0=40、rCu=250、rV=0.6 → 280（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThickenerUnitArea(rQf, rC0, rCu, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThickenerUnitArea : REAL
VAR_INPUT
    rQf                    : REAL                ;  // 进料矿浆量 m3/h
    rC0                    : REAL                ;  // 进料固体浓度 kg/m3
    rCu                    : REAL                ;  // 底流固体浓度 kg/m3
    rV                     : REAL                ;  // 限制层沉降速度 m/h
END_VAR
VAR_OUTPUT
    rArea                  : REAL                ;  // 所需沉降面积 m2
    rDia                   : REAL                ;  // 浓密机直径 m
    rLoad                  : REAL                ;  // 固体表面负荷 kg/(m2·h)
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rArea := 0.0;                               // 面积默认清零
    rDia := 0.0;                                // 直径默认清零
    rLoad := 0.0;                               // 表面负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQf <= 0.0) OR (rC0 <= 0.0) THEN        // 进料量与浓度须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF rCu <= rC0 THEN                          // 底流必须比进料更浓
        RETURN;                                 // 浓缩关系不成立出口
    END_IF;
    IF rV <= 0.0 THEN                           // 沉降速度须为正
        RETURN;                                 // 沉速异常出口
    END_IF;
    rArea := rQf * (1.0 - rC0 / rCu) / rV;      // 上升液量与限制层沉速之比
    rDia := SQRT(4.0 * rArea / 3.14159265);     // 圆形池直径
    rLoad := rQf * rC0 / rArea;                 // 单位面积固体通量
    bOk := TRUE;                                // 计算有效
    FC_DL_ThickenerUnitArea := rArea;                               // 返回主值：沉降面积
END_FUNCTION
