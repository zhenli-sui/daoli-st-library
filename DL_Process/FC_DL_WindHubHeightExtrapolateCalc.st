(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindHubHeightExtrapolateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   把测风塔/激光雷达某高度的风速按幂律外推到轮毂高度，并给出切变指数校验。
 *   外推是场站发电量评估的第一个坑：同一测风塔用 alpha=0.14 与 0.25 外推，
 *   轮毂风速能差 0.6 m/s，AEP 差 10% 以上。alpha 必须按地表类别选并现场反算校核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（冷气候附录、湍流与切变）、IEC 61400-12-1:2017（站点标定与风切变）、GB/T 19963.1-2021 风电场接入电力系统技术规定（一次调频、有功控制）、GB/T 18451.2 功率特性、《风电场工程技术手册》机位与测风章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做场站级工艺量计算
 * 接口约定 (Contract)   : 工程量一律 REAL 并在注释标单位；风速 m/s、功率 kW、温度 degC；
 *                         输出越界钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   v_hub = v_ref · (h_hub / h_ref)^alpha
//   alpha 实测 = ln(v2/v1) / ln(h2/h1)（两高度有实测时由调用方另算后传入校核）
// 调用示例 / usage:
//   rV := FC_DL_WindHubHeightExtrapolateCalc(rSpeedRef := 6.8, rHeightRef := 10.0,
//         rHeightHub := 90.0, rShearAlpha := 0.20, rSpeedHub => rVh,
//         rRatio => rR, bImplausible => bBad);
// 扫描周期 / 1 s（场站级统计任务；10 min 平均由调用方窗口给出）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindHubHeightExtrapolateCalc : REAL
VAR_INPUT
    rSpeedRef    : REAL;   // 参考高度实测风速 [m/s] / reference speed
    rHeightRef   : REAL;   // 参考高度 [m] / reference height
    rHeightHub   : REAL;   // 目标（轮毂）高度 [m] / hub height
    rShearAlpha  : REAL;   // 风切变指数 [-]，陆上 0.11~0.30
END_VAR
VAR_OUTPUT
    rSpeedHub     : REAL;   // 外推风速 [m/s] / extrapolated speed
    rRatio        : REAL;   // 高度比 [-] / height ratio
    bImplausible  : BOOL;   // 参数不合物理 / implausible
END_VAR
VAR CONSTANT
    DL_AMIN : REAL := 0.05;   // 合理下沿 [-]
    DL_AMAX : REAL := 0.40;   // 合理上沿 [-]
END_VAR

// 段 1｜预置
rSpeedHub := rSpeedRef;
rRatio := 1.0;
bImplausible := FALSE;

// 段 2｜参数闸
IF (rHeightRef <= 0.0) OR (rHeightHub <= 0.0) OR (rSpeedRef <= 0.0) THEN
    bImplausible := TRUE;
    RETURN;
END_IF;
IF (rShearAlpha < DL_AMIN) OR (rShearAlpha > DL_AMAX) THEN
    bImplausible := TRUE;    // 超出 0.05~0.40 多为录入错误或测风异常
    RETURN;
END_IF;

// 段 3｜幂律外推
rRatio := rHeightHub / rHeightRef;
rSpeedHub := rSpeedRef * EXPT(rRatio, rShearAlpha);
FC_DL_WindHubHeightExtrapolateCalc := rSpeedHub;
END_FUNCTION
