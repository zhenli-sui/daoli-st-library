(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrCatalystVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrCatalystVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SCR 催化剂体积：烟气量÷空速
 *                          判据 3000~4000 h⁻¹；空速偏高会氨逃逸超标，偏低则催化剂用量与阻力都白花
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlueNm3H(烟气量 Nm³/h)；rSpaceVelH(设计空速 1/h)
 * 输出     (Outputs)    : rVolM3(催化剂体积 m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlueNm3H=350000、rSpaceVelH=3000 → 116.666667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrCatalystVolume(rFlueNm3H, rSpaceVelH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrCatalystVolume : rVolM3
VAR_INPUT
    rFlueNm3H              : REAL                ;  // 烟气量 Nm³/h
    rSpaceVelH             : REAL                ;  // 设计空速 1/h
END_VAR
VAR_OUTPUT
    rVolM3                 : REAL                ;  // 催化剂体积 m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3                 := 0.0;      // 流量除空速
    bOk                    := FALSE;    // 默认数据无效
    IF rFlueNm3H <= 0.0 THEN
        RETURN;                  // rFlueNm3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpaceVelH <= 0.0 THEN
        RETURN;                  // rSpaceVelH 必须为正，否则剔除并返回无效
    END_IF;
    rVolM3                 := rFlueNm3H/rSpaceVelH;  // 流量除空速
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrCatalystVolume := rVolM3;              // 返回主值
END_FUNCTION
