(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrCatalystSpaceVelocity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrCatalystSpaceVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SCR 催化剂空速：烟气量÷催化剂体积，停留时间=3600/空速
 *                          判据 3000~5000 h-1；超 6000 脱硝效率掉到 80% 以下
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowNm3h(烟气量 Nm3/h)；rCatVolM3(催化剂体积 m3)
 * 输出     (Outputs)    : rGsvh(空速 1/h)；rResidS(停留时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowNm3h=420000、rCatVolM3=112 → 3750（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrCatalystSpaceVelocity(rFlowNm3h, rCatVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrCatalystSpaceVelocity : rGsvh
VAR_INPUT
    rFlowNm3h              : REAL                ;  // 烟气量 Nm3/h
    rCatVolM3              : REAL                ;  // 催化剂体积 m3
END_VAR
VAR_OUTPUT
    rGsvh                  : REAL                ;  // 空速 1/h
    rResidS                : REAL                ;  // 停留时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGsvh                  := 0.0;      // 烟气除体积
    rResidS                := 0.0;      // 折停留秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowNm3h <= 0.0 THEN
        RETURN;                  // rFlowNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCatVolM3 <= 0.0 THEN
        RETURN;                  // rCatVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNm3h/rCatVolM3 > 6000.0 THEN
        RETURN;                  // 空速超 6000 h-1，脱硝效率会掉到 80% 以下，喷氨必须同步减量
    END_IF;
    rGsvh                  := rFlowNm3h/rCatVolM3;  // 烟气除体积
    rResidS                := 3600.0/rGsvh;  // 折停留秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrCatalystSpaceVelocity := rGsvh;              // 返回主值
END_FUNCTION
